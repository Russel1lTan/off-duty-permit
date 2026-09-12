param([ValidateSet('victory-write','victory-read','defeat-write','defeat-read')][string]$Phase='victory-write', [ValidateSet('F06','F07')][string]$BranchId='F07')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$bundle=Join-Path $root "artifacts/$BranchId/native-$($Phase.Split('-')[0])"
New-Item -ItemType Directory -Force $bundle | Out-Null
Copy-Item (Join-Path $root "builds/$BranchId/OffDutyPermit.exe"),(Join-Path $root "builds/$BranchId/OffDutyPermit.pck") $bundle -Force
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class GameKeys {
 [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
 [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code,uint type);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern void keybd_event(byte key,byte scan,uint flags,UIntPtr extra);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out Rect r);
 public struct Rect {public int Left,Top,Right,Bottom;}
}
"@
[void][GameKeys]::SetThreadDpiAwarenessContext([IntPtr]::new(-4))
$info=[Diagnostics.ProcessStartInfo]::new()
$info.FileName=Join-Path $bundle 'OffDutyPermit.exe'
$info.WorkingDirectory=$bundle
$info.UseShellExecute=$false
$info.CreateNoWindow=$true
$info.RedirectStandardOutput=$true
$info.RedirectStandardError=$true
foreach($arg in @('--resolution','960x540','--position','80,80','--','--portable')){$info.ArgumentList.Add($arg)}
$proc=[Diagnostics.Process]::Start($info)
$outTask=$proc.StandardOutput.ReadToEndAsync()
$errTask=$proc.StandardError.ReadToEndAsync()
Start-Sleep -Milliseconds 1500
$proc.Refresh()
if($proc.MainWindowHandle -eq 0){throw 'No exported game window'}
[void][GameKeys]::SetForegroundWindow($proc.MainWindowHandle)
function Key([byte]$code,[int]$hold=70) {
 [GameKeys]::keybd_event($code,[byte][GameKeys]::MapVirtualKey($code,0),0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds $hold
 [GameKeys]::keybd_event($code,[byte][GameKeys]::MapVirtualKey($code,0),2,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 180
}
function WalkGame([double]$distance) { Key $(if($distance -ge 0){68}else{65}) ([int]([Math]::Abs($distance)/260*1000)) }
function Enter {Key 13}
function Interact {Key 69; Enter}
function Shot([string]$name) {
 $rect=[GameKeys+Rect]::new()
 [void][GameKeys]::GetWindowRect($proc.MainWindowHandle,[ref]$rect)
 $bmp=[Drawing.Bitmap]::new($rect.Right-$rect.Left,$rect.Bottom-$rect.Top)
 $g=[Drawing.Graphics]::FromImage($bmp)
 $g.CopyFromScreen($rect.Left,$rect.Top,0,0,$bmp.Size)
 $bmp.Save((Join-Path $root "artifacts/$BranchId/package-$Phase-$name.png"))
 $g.Dispose();$bmp.Dispose()
}
try {
 Shot 'title'
 if($Phase.EndsWith('write')) {
  Enter
  WalkGame 980; Interact
  WalkGame 480; Interact
  WalkGame 875; Interact
  Shot 'battle-start'
  if($Phase.StartsWith('victory')) {
   Enter; Start-Sleep -Milliseconds 1000
   Key 40; Enter; Start-Sleep -Milliseconds 1000
   Key 40; Key 40; Enter; Start-Sleep -Milliseconds 1000
   Enter; Start-Sleep -Milliseconds 1000
   Enter; Start-Sleep -Milliseconds 1000
  } else {
   for($i=0;$i -lt 4;$i++){Enter;Start-Sleep -Milliseconds 1000}
  }
  Shot 'result'
  Enter
  Shot 'exploration'
 } else {
  Key 40; Enter
  WalkGame 875; Key 69
  Shot 'restored-encounter'
  Enter
 }
 Key 27; Key 40; Enter
 Shot 'saved'
 $save=Get-Content (Join-Path $bundle 'save/slot.json') -Raw | ConvertFrom-Json
 $outcome=$Phase.Split('-')[0]
 if($save.battle_results.office_deadline -ne $outcome -or $save.scene_id -ne 'office' -or $save.quest_completed){throw 'Native battle save state mismatch'}
 Key 40;Key 40;Enter;Key 40;Enter
 Key 40;Key 40;Enter
 if(-not $proc.WaitForExit(5000)){throw 'Native exit button did not quit'}
 $log=$outTask.GetAwaiter().GetResult()+$errTask.GetAwaiter().GetResult()
 $log | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.log")
 if($proc.ExitCode -ne 0 -or $log -match '(?im)(ERROR:|SCRIPT ERROR|WARNING:.*leak)'){throw 'Exported runtime reported an error'}
 @{phase=$Phase;exit_code=$proc.ExitCode;native_keyboard=$true;exe=$info.FileName;exe_sha256=(Get-FileHash $info.FileName).Hash;pck_sha256=(Get-FileHash (Join-Path $bundle "OffDutyPermit.pck")).Hash;save=$save} | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.json")
 Write-Output "PASS native exported $Phase"
} finally {
 if(-not $proc.HasExited){$proc.Kill($true);$proc.WaitForExit()}
}
