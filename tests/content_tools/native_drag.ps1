param([int]$EditorPid,[int]$FromX,[int]$FromY,[int]$ToX,[int]$ToY,[switch]$ScreenCoords)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DragInput {
 [StructLayout(LayoutKind.Sequential)] public struct Point { public int X,Y; }
 [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr value);
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h,ref Point p);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint flags,uint dx,uint dy,uint data,UIntPtr extra);
}
"@
[void][DragInput]::SetThreadDpiAwarenessContext([IntPtr]::new(-4))
$editorProcess=Get-Process -Id $EditorPid
$handle=$editorProcess.MainWindowHandle
if($handle -eq 0){throw 'No editor window'}
if(-not $ScreenCoords){[void][DragInput]::SetForegroundWindow($handle)}
$start=[DragInput+Point]::new();$start.X=$FromX;$start.Y=$FromY
$end=[DragInput+Point]::new();$end.X=$ToX;$end.Y=$ToY
if(-not $ScreenCoords){
[void][DragInput]::ClientToScreen($handle,[ref]$start)
[void][DragInput]::ClientToScreen($handle,[ref]$end)
}
[void][DragInput]::SetCursorPos($start.X,$start.Y)
Start-Sleep -Milliseconds 200
[DragInput]::mouse_event(2,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 180
for($step=1;$step -le 30;$step++){
 [void][DragInput]::SetCursorPos([int]($start.X+($end.X-$start.X)*$step/30),[int]($start.Y+($end.Y-$start.Y)*$step/30))
 Start-Sleep -Milliseconds 40
}
[DragInput]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
