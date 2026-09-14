param([int]$Index=0)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class NativeMenuKeys {
[DllImport("user32.dll")] public static extern void keybd_event(byte b,byte scan,uint flags,UIntPtr extra);
}
"@
function Key([byte]$Code) {
 [NativeMenuKeys]::keybd_event($Code,0,0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 50
 [NativeMenuKeys]::keybd_event($Code,0,2,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 60
}
for($i=0;$i -lt $Index;$i++){Key 40}
Key 13
