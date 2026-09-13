param([ValidateSet('statuses-write','statuses-read')][string]$Phase='statuses-write', [ValidateSet('F12')][string]$BranchId='F12', [switch]$CrashAfterSave)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$bundle=Join-Path $root "artifacts/$BranchId/native-$($Phase.Split('-')[0])"
New-Item -ItemType Directory -Force $bundle | Out-Null
foreach($artifactName in @('OffDutyPermit.exe','OffDutyPermit.pck')) {
 $sourceFile=Join-Path $root "builds/$BranchId/$artifactName"
 $targetFile=Join-Path $bundle $artifactName
 if((Test-Path -LiteralPath $targetFile) -and (Get-FileHash $sourceFile).Hash -eq (Get-FileHash $targetFile).Hash){continue}
 Copy-Item -LiteralPath $sourceFile -Destination $targetFile -Force
}
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class GameKeys {
 [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
 [StructLayout(LayoutKind.Sequential)] public struct Point { public int X,Y; }
 [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref Point point);
 [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code,uint type);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint flags,uint dx,uint dy,uint data,UIntPtr extra);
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
 if([GameKeys]::GetForegroundWindow() -ne $proc.MainWindowHandle) {
  [void][GameKeys]::SetForegroundWindow($proc.MainWindowHandle)
  $focusRect=[GameKeys+Rect]::new()
  [void][GameKeys]::GetWindowRect($proc.MainWindowHandle,[ref]$focusRect)
  [void][GameKeys]::SetCursorPos($focusRect.Left+180,$focusRect.Top+22)
  [GameKeys]::mouse_event(2,0,0,0,[UIntPtr]::Zero)
  [GameKeys]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 150
  if([GameKeys]::GetForegroundWindow() -ne $proc.MainWindowHandle){throw 'Game window did not acquire native keyboard focus'}
 }
 [GameKeys]::keybd_event($code,[byte][GameKeys]::MapVirtualKey($code,0),0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds $hold
 [GameKeys]::keybd_event($code,[byte][GameKeys]::MapVirtualKey($code,0),2,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 180
}
function WalkGame([double]$distance) { Key $(if($distance -ge 0){68}else{65}) ([int]([Math]::Abs($distance)/260*1000)) }
function ClickGame([int]$x,[int]$y) {
 $rect=[GameKeys+Rect]::new()
 [void][GameKeys]::GetWindowRect($proc.MainWindowHandle,[ref]$rect)
 $origin=[GameKeys+Point]::new()
 [void][GameKeys]::ClientToScreen($proc.MainWindowHandle,[ref]$origin)
 [void][GameKeys]::SetCursorPos($origin.X+[int]($x*0.75),$origin.Y+[int]($y*0.75))
 [GameKeys]::mouse_event(2,0,0,0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 70
 [GameKeys]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 180
}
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
function BattleWait { Start-Sleep -Milliseconds 1600 }
function BattleItem([int]$index) {
 ClickGame 475 620
 ClickGame 270 550
 ClickGame 205 550
 for($i=0;$i -lt $index;$i++){Key 40}
 Key 39;Enter
 BattleWait
}
try {
 Shot 'title'
 if($Phase.EndsWith('write')) {
  Enter
  WalkGame 200;Key 69
  for($i=0;$i -lt 3;$i++){Key 40}
  Enter;Enter
  Key 69
  for($i=0;$i -lt 5;$i++){Key 40}
  Enter;Enter
  Key 67;ClickGame 580 309;Key 39;Enter
  ClickGame 580 403;Key 39;Enter;Key 27
  WalkGame 780;Interact
  WalkGame 480;Interact
  WalkGame 720;Interact;Enter
  Shot 'rack'
  Key 73;ClickGame 194 162;Key 40;Key 39;Enter
  Shot 'tea-used'
  Key 27;Key 67;Shot 'character';Key 27
  WalkGame -845;Interact
  WalkGame -90;Key 69;Shot 'tea-check'
  Enter;Key 40;Enter
  WalkGame 200;Interact
  WalkGame 875;Interact
  BattleItem 2
  Shot 'fired-up'
  ClickGame 122 620;BattleWait
  Shot 'bureaucracy'
  BattleItem 0
  Shot 'cleansed'
  BattleItem 1
  ClickGame 300 620;ClickGame 200 565;Key 39;Enter;BattleWait
  Shot 'skill-used'
  ClickGame 122 620;BattleWait
  ClickGame 122 620;BattleWait
  Shot 'victory'
  ClickGame 280 620
 } else {
  $beforeRaw=Get-Content (Join-Path $bundle 'save/slot.json') -Raw
  Key 40;Enter
  Key 67;Shot 'restored-one-encounter';Key 27
 }
 Key 27;Key 40;Enter
 Shot 'saved'
 $save=Get-Content (Join-Path $bundle 'save/slot.json') -Raw | ConvertFrom-Json
 if($save.version -ne 6 -or $save.rpg_schema_version -ne 5){throw 'F12 schema missing'}
 if($save.rpg.player.xp_total -ne 12 -or $save.rpg.equipment.weapon -ne 'rubber_stamp' -or $save.rpg.equipment.outfit -ne 'work_apron'){throw 'F12 XP or equipment mismatch'}
 if($save.rpg.objective_resolutions.street_firstaid_cache.method -ne 'observe' -or $save.battle_results.office_deadline -ne 'victory'){throw 'F12 check or battle incomplete'}
 if($save.inventory.pep_tonic -ne 1 -or $save.inventory.clean_bandage -ne 1 -or $save.inventory.mint_tea -ne 1){throw 'F12 actual item consumption mismatch'}
 if($save.rpg.persistent_statuses.Count -ne 1 -or $save.rpg.persistent_statuses[0].definition_id -ne 'clear_head' -or $save.rpg.persistent_statuses[0].remaining -ne 1){throw 'F12 persistent remaining1 missing'}
 if($Phase.EndsWith('read') -and (Get-Content (Join-Path $bundle 'save/slot.json') -Raw) -ne $beforeRaw){throw 'F12 restart changed snapshot'}
 if($CrashAfterSave) {
  $proc.Kill($true);$proc.WaitForExit()
 } else {
  Key 40;Key 40;Enter;Key 40;Enter
  Key 40;Key 40;Enter
  if(-not $proc.WaitForExit(5000)){throw 'Native exit failed'}
 }
 $log=$outTask.GetAwaiter().GetResult()+$errTask.GetAwaiter().GetResult()
 $log | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.log")
 if(((-not $CrashAfterSave) -and $proc.ExitCode -ne 0) -or $log -match '(?im)(ERROR:|SCRIPT ERROR|WARNING:.*leak)'){throw 'Exported runtime error'}
 @{phase=$Phase;exit_code=$proc.ExitCode;intentional_kill_after_save=[bool]$CrashAfterSave;native_keyboard=$true;exe_sha256=(Get-FileHash $info.FileName).Hash;pck_sha256=(Get-FileHash (Join-Path $bundle "OffDutyPermit.pck")).Hash;save=$save} | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.json")
 Write-Output "PASS native exported $Phase"
} finally {
 if(-not $proc.HasExited){$proc.Kill($true);$proc.WaitForExit()}
}
