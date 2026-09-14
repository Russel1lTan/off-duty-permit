param([ValidateSet('statuses-write','statuses-read','permit-write','permit-read','sign-write','sign-read','defeat-write','defeat-read')][string]$Phase='statuses-write', [ValidateSet('F12_5','F12_6A','F12_6B','F12_6C')][string]$BranchId='F12_5', [switch]$CrashAfterSave)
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
if($Phase -eq 'statuses-write') {
 New-Item -ItemType Directory -Force (Join-Path $bundle 'save') | Out-Null
 Copy-Item -LiteralPath (Join-Path $root 'tests/fixtures/f12/before.json') -Destination (Join-Path $bundle 'save/slot.json') -Force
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

# Estimated coordinates belong only to this test driver, never written to the game.
$script:footX=110.0;$script:footY=588.0
function TrackSpawn([double]$x,[double]$y){$script:footX=$x;$script:footY=$y;Start-Sleep -Milliseconds 200}
function GoX([double]$x){$distance=$x-$script:footX;if([Math]::Abs($distance) -gt 2){WalkGame $distance};$script:footX=$x}
function GoY([double]$y){$distance=$y-$script:footY;if([Math]::Abs($distance) -gt 2){Key $(if($distance -ge 0){83}else{87}) ([int]([Math]::Abs($distance)/260*1000))};$script:footY=$y}
function TavernExit {GoY 620;GoX 1202;GoY 475;Shot 'tavern-door';Interact;TrackSpawn 140 580}
function StreetOffice {GoY 620;GoX 910;GoY 480;Shot 'office-door';Interact;TrackSpawn 110 596}
function OfficeStreet {GoX 82;GoY 468;Interact;TrackSpawn 910 580}
function Boss {GoY 500;GoX 380}
function OfficeBackRow {GoY 510}
function SaveAndTitle {
 Key 27;Key 40;Enter;Shot 'saved'
 Key 40;Key 40;Enter;Key 40;Enter
}
function QuitTitle {Key 40;Key 40;Enter}
try {
 Shot 'title'
 if($Phase.EndsWith('read')) {
  $beforeRaw=Get-Content (Join-Path $bundle 'save/slot.json') -Raw
  $save=$beforeRaw | ConvertFrom-Json
  Key 40;Enter
  if($Phase -in @('permit-read','sign-read')) {
   if($save.spawn_id -eq 'from_tavern'){TrackSpawn 140 580}else{TrackSpawn 910 580}
   GoY 620;GoX 1180;GoY 475;Shot 'exit-prompt';Interact;Shot 'ending';Key 40;Enter
  } else {
   TrackSpawn 110 596
   Key 67;Shot 'restored';Key 27
   SaveAndTitle;QuitTitle
   if((Get-Content (Join-Path $bundle 'save/slot.json') -Raw) -ne $beforeRaw){throw 'F12.5 restart changed RPG snapshot'}
  }
 } elseif($Phase -eq 'permit-write') {
  Enter;TrackSpawn 110 588
  Boss;Shot 'barkeep';Interact;Enter
  GoX 880;Shot 'cabinet';Interact;Enter;Enter
  TavernExit;StreetOffice
  GoY 514;GoX 330;Shot 'clerk';Interact;Enter
  GoX 82;GoY 468;Interact;TrackSpawn 910 580
  GoY 620;GoX 1020;GoY 598;Shot 'guard';Interact;Enter
  SaveAndTitle;QuitTitle
 } elseif($Phase -eq 'sign-write') {
  Enter;TrackSpawn 110 588
  # Explicit two-dimensional loop around the central table before leaving.
  GoX 470;GoY 510;GoX 700;GoY 620;Shot 'table-loop'
  GoX 1202;GoY 475;Interact;TrackSpawn 140 580
  GoX 442;GoY 516;Shot 'notice';Interact;Enter
  GoY 620;GoX 1020;GoY 598;Shot 'guard';Interact;Enter
  SaveAndTitle;QuitTitle
 } else {
  if($Phase -eq 'statuses-write'){Key 40;Enter}else{Enter}
  TrackSpawn 110 588
  Boss;Key 69
  for($i=0;$i -lt 3;$i++){Key 40}
  Enter;Enter
  if($Phase -eq 'statuses-write') {
   Key 69;for($i=0;$i -lt 5;$i++){Key 40};Enter;Enter
   Key 67;ClickGame 580 309;Key 39;Enter
   ClickGame 580 403;Key 39;Enter;Key 27
  }
  TavernExit;StreetOffice
  OfficeBackRow
  if($Phase -eq 'statuses-write') {
   GoX 838;Shot 'rack';Interact;Enter
   Key 73;ClickGame 194 162;Key 40;Key 39;Enter;Shot 'tea-used';Key 27
   Key 67;Shot 'character';Key 27
   GoX 82;GoY 468;Interact;TrackSpawn 910 580
   GoY 620;GoX 542;GoY 616;Key 69;Shot 'tea-check';Enter;Key 40;Enter
   GoY 620;GoX 910;GoY 480;Interact;TrackSpawn 110 596
   GoY 510
  }
  GoX 1030;GoY 528;GoX 1132;Shot 'battle-foot';Interact
  if($Phase -eq 'statuses-write') {
   BattleItem 2;Shot 'fired-up'
   ClickGame 122 620;BattleWait;Shot 'bureaucracy'
   BattleItem 0;Shot 'cleansed'
   BattleItem 1
   ClickGame 300 620;ClickGame 200 565;Key 39;Enter;BattleWait;Shot 'skill-used'
   ClickGame 122 620;BattleWait
   ClickGame 122 620;BattleWait
  } else {
   for($i=0;$i -lt 4;$i++){ClickGame 122 620;BattleWait}
  }
  Shot 'battle-result';ClickGame 280 620;Shot 'returned'
  GoX 1050;GoY 608;Shot 'return-movement'
  SaveAndTitle;QuitTitle
 }
 if(-not $proc.WaitForExit(5000)){throw 'Native exit failed'}
 $log=$outTask.GetAwaiter().GetResult()+$errTask.GetAwaiter().GetResult()
 $log | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.log")
 if($proc.ExitCode -ne 0 -or $log -match '(?im)(ERROR:|SCRIPT ERROR|WARNING:.*leak)'){throw 'Exported runtime error'}
 $save=Get-Content (Join-Path $bundle 'save/slot.json') -Raw | ConvertFrom-Json
 if($save.version -ne 6 -or $save.rpg_schema_version -ne 5){throw 'F12.5 changed save schema'}
 if($Phase.StartsWith('statuses')) {
  if($save.rpg.player.xp_total -ne 12 -or $save.rpg.equipment.weapon -ne 'rubber_stamp' -or $save.rpg.equipment.outfit -ne 'work_apron'){throw 'XP or equipment mismatch'}
  if($save.rpg.objective_resolutions.street_firstaid_cache.method -ne 'observe' -or $save.battle_results.office_deadline -ne 'victory'){throw 'Check or battle incomplete'}
  if($save.inventory.pep_tonic -ne 1 -or $save.inventory.clean_bandage -ne 1 -or $save.inventory.mint_tea -ne 1){throw 'Item consumption mismatch'}
  if($save.rpg.persistent_statuses.Count -ne 1 -or $save.rpg.persistent_statuses[0].remaining -ne 1){throw 'Persistent remaining1 missing'}
 } elseif($Phase.StartsWith('defeat')) {
  if($save.battle_results.office_deadline -ne 'defeat' -or $save.rpg.player.hp -ne 1 -or $save.rpg.player.xp_total -ne 0){throw 'Defeat penalty mismatch'}
 } else {
  $method=if($Phase.StartsWith('sign')){'closed_sign'}else{'permit'}
  if(-not $save.gate_resolved -or $save.gate_method -ne $method -or $save.quest_completed){throw 'Main route save mismatch'}
 }
 @{phase=$Phase;exit_code=$proc.ExitCode;native_keyboard=$true;exe_sha256=(Get-FileHash $info.FileName).Hash;pck_sha256=(Get-FileHash (Join-Path $bundle 'OffDutyPermit.pck')).Hash;save=$save} | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.json")
 Write-Output "PASS native exported F12.5 $Phase"
} finally {
 if(-not $proc.HasExited){Shot 'failure';$proc.Kill($true);$proc.WaitForExit()}
}
