param([int]$Index=0,[int]$EditorPid=0)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class NativeMenuKeys {
[DllImport("user32.dll")] public static extern void keybd_event(byte b,byte scan,uint flags,UIntPtr extra);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
if($EditorPid -gt 0){
 $editorProcess=Get-Process -Id $EditorPid
 $handle=$editorProcess.MainWindowHandle
 if($handle -eq 0){throw 'No editor window'}
 if(-not [NativeMenuKeys]::SetForegroundWindow($handle)){throw 'Could not focus editor window'}
 Start-Sleep -Milliseconds 200
}
function Key([byte]$Code) {
 [NativeMenuKeys]::keybd_event($Code,0,0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 50
 [NativeMenuKeys]::keybd_event($Code,0,2,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 60
}
for($i=0;$i -lt $Index;$i++){Key 40}
Key 13
