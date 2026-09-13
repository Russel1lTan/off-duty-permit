param([ValidateSet('growth-write','growth-read')][string]$Phase='growth-write', [ValidateSet('F10')][string]$BranchId='F10')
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
function SelectSkill([bool]$heavy) {
 Key 40; Enter
 Shot 'battle-skill-picker'
 ClickGame 210 $(if($heavy){607}else{559})
 Key 39; Enter
 Start-Sleep -Milliseconds 1000
}
function BuyHeavy {
 Key 75
 ClickGame 250 240
 Key 39; Enter; Enter
 Shot 'skill-purchase'
 Key 27
}
try {
 Shot 'title'
 if($Phase.EndsWith('write')) {
  Enter
  WalkGame 200; Key 69
  for($i=0;$i -lt 6;$i++){Key 40}
  Enter; Enter; Enter
  Key 69
  for($i=0;$i -lt 5;$i++){Key 40}
  Enter; Enter
  Key 69;Key 40;Key 40;Key 40;Enter;Enter
  Key 67
  foreach($rowY in @(309,403,497)){ClickGame 580 $rowY;Key 39;Enter}
  Shot 'equipment'
  Key 27
  WalkGame 780;Interact
  WalkGame 480;Interact
  WalkGame 185;Key 69;Key 40;Enter;Enter;Enter
  Shot 'level2'
  Key 67;ClickGame 150 179;Enter
  Shot 'attribute'
  Key 27
  BuyHeavy
  WalkGame -310;Interact
  WalkGame -215;Interact;Enter
  WalkGame 555;Interact;Enter
  Shot 'noncombat-level3'
  BuyHeavy
  WalkGame -230;Interact
  WalkGame 875;Interact
  SelectSkill $true
  Shot 'heavy-hit'
  SelectSkill $false
  Enter;Start-Sleep -Milliseconds 1000
  Shot 'victory'
  Enter
 } else {
  $beforeRaw=Get-Content (Join-Path $bundle 'save/slot.json') -Raw
  Key 40;Enter
  Key 67;Shot 'restored-character';Key 27
  Key 75;ClickGame 250 240;Shot 'restored-skill';Key 27
  WalkGame 875;Key 69
  Shot 'practice-available'
  Enter
 }
 Key 27;Key 40;Enter
 Shot 'saved'
 $save=Get-Content (Join-Path $bundle 'save/slot.json') -Raw | ConvertFrom-Json
 if($save.version -ne 4 -or $save.rpg_schema_version -ne 3){throw 'F10 schema missing'}
 if($save.rpg.player.xp_total -ne 44 -or $save.rpg.player.allocated_attributes.body -ne 1 -or $save.rpg.player.skills.heavy_stamp -ne 2 -or $save.rpg.player.hp -ne 12){throw 'F10 XP allocation skill or HP mismatch'}
 if($save.rpg.equipment.weapon -ne 'rubber_stamp' -or $save.rpg.equipment.outfit -ne 'work_apron' -or $save.rpg.equipment.trinket -ne 'reading_glasses' -or $save.battle_results.office_deadline -ne 'victory' -or -not $save.gate_resolved){throw 'F10 equipment battle or noncombat gate mismatch'}
 if($Phase.EndsWith('read') -and (Get-Content (Join-Path $bundle 'save/slot.json') -Raw) -ne $beforeRaw){throw 'F10 restart changed snapshot'}
 Key 40;Key 40;Enter;Key 40;Enter
 Key 40;Key 40;Enter
 if(-not $proc.WaitForExit(5000)){throw 'Native exit failed'}
 $log=$outTask.GetAwaiter().GetResult()+$errTask.GetAwaiter().GetResult()
 $log | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.log")
 if($proc.ExitCode -ne 0 -or $log -match '(?im)(ERROR:|SCRIPT ERROR|WARNING:.*leak)'){throw 'Exported runtime error'}
 @{phase=$Phase;exit_code=$proc.ExitCode;native_keyboard=$true;exe_sha256=(Get-FileHash $info.FileName).Hash;pck_sha256=(Get-FileHash (Join-Path $bundle "OffDutyPermit.pck")).Hash;save=$save} | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.json")
 Write-Output "PASS native exported $Phase"
} finally {
 if(-not $proc.HasExited){$proc.Kill($true);$proc.WaitForExit()}
}
