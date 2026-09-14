param([int]$Index=0,[int]$EditorPid=0)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class NativeMenuKeys {
[DllImport("user32.dll")] public static extern void keybd_event(byte b,byte scan,uint flags,UIntPtr extra);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint processId);
}
"@
if($EditorPid -gt 0){
 $editorProcess=Get-Process -Id $EditorPid
 $handle=$editorProcess.MainWindowHandle
 $foregroundHandle=[NativeMenuKeys]::GetForegroundWindow()
 [uint32]$foregroundProcessId=0
 [void][NativeMenuKeys]::GetWindowThreadProcessId($foregroundHandle,[ref]$foregroundProcessId)
 Write-Output "NATIVE_FOCUS editor=$EditorPid main=$handle foreground=$foregroundHandle foreground_pid=$foregroundProcessId"
 if($handle -eq 0){throw 'No editor window'}
 if($foregroundProcessId -ne $EditorPid -and -not [NativeMenuKeys]::SetForegroundWindow($handle)){throw 'Could not focus editor window'}
 Start-Sleep -Milliseconds 200
 [void][NativeMenuKeys]::GetWindowThreadProcessId([NativeMenuKeys]::GetForegroundWindow(),[ref]$foregroundProcessId)
 if($foregroundProcessId -ne $EditorPid){throw 'Foreground window does not belong to requested editor'}
}
function Key([byte]$Code) {
 [NativeMenuKeys]::keybd_event($Code,0,0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 50
 [NativeMenuKeys]::keybd_event($Code,0,2,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 60
}
for($i=0;$i -lt $Index;$i++){Key 40}
Key 13
