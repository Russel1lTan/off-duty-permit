param([ValidateSet('checks-write','checks-read')][string]$Phase='checks-write', [ValidateSet('F11')][string]$BranchId='F11')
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
try {
 Shot 'title'
 if($Phase.EndsWith('write')) {
  Enter
  WalkGame 200;Key 69
  for($i=0;$i -lt 5;$i++){Key 40}
  Enter;Enter
  WalkGame 265;Interact;Enter
  WalkGame 515;Interact
  WalkGame 280;Key 69
  Shot 'unmet'
  Enter
  Shot 'failure'
  Key 40;Enter
  Key 67;ClickGame 580 497;Key 39;Enter
  Shot 'glasses'
  Key 27;Key 69
  Shot 'met'
  Enter;Key 40;Enter
  Key 69;Shot 'cache-completed';Enter
  WalkGame 200;Interact
  WalkGame 50;Key 69;Enter
  Shot 'drawer-failure'
  Enter;Key 40;Enter
  Shot 'pry-result'
  Key 40;Enter
  WalkGame 505;Key 69;Key 40;Key 40;Enter;Enter
  Shot 'clerk-failure'
  Key 40;Enter
  WalkGame -370;Key 69;Key 40;Key 40;Enter
  Shot 'board'
  Enter;Key 40;Enter
 } else {
  $beforeRaw=Get-Content (Join-Path $bundle 'save/slot.json') -Raw
  Key 40;Enter
  WalkGame 50;Key 69
  Shot 'restored-drawer'
  Enter
  WalkGame 135;Key 69;Key 40;Key 40;Enter
  Shot 'restored-hint'
  Enter
 }
 Key 27;Key 40;Enter
 Shot 'saved'
 $save=Get-Content (Join-Path $bundle 'save/slot.json') -Raw | ConvertFrom-Json
 if($save.version -ne 5 -or $save.rpg_schema_version -ne 4){throw 'F11 schema missing'}
 if($save.rpg.player.xp_total -ne 4 -or $save.rpg.player.hp -ne 24 -or $save.rpg.equipment.trinket -ne 'reading_glasses'){throw 'F11 XP HP or equipment mismatch'}
 if($save.rpg.objective_resolutions.street_firstaid_cache.method -ne 'observe' -or $save.rpg.objective_resolutions.office_supply_drawer.method -ne 'pry' -or $save.rpg.objective_resolutions.clerk_bonus_hint.method -ne 'read' -or -not $save.rpg.content_flags.clerk_hint_known){throw 'F11 objective methods or flag mismatch'}
 if($save.inventory.cool_tea -ne 1 -or $save.inventory.healing_tonic -ne 1 -or $save.inventory.crowbar -ne 1 -or $save.battle_results.PSObject.Properties.Count -gt 0){throw 'F11 rewards tool or unexpected battle mismatch'}
 if($Phase.EndsWith('read') -and (Get-Content (Join-Path $bundle 'save/slot.json') -Raw) -ne $beforeRaw){throw 'F11 restart changed snapshot'}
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
