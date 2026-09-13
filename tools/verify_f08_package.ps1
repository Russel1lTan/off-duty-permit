param([ValidateSet('victory-write','victory-read','defeat-write','defeat-read')][string]$Phase='victory-write', [ValidateSet('F08')][string]$BranchId='F08')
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
  WalkGame 200; Key 69
  Key 40; Key 40; Key 40; Enter; Enter
  Shot 'supplies'
  WalkGame 780; Interact
  WalkGame 480; Interact
  WalkGame 875; Interact
  Shot 'battle-start'
  if($Phase.StartsWith('victory')) {
   Enter; Start-Sleep -Milliseconds 1000
   Key 40; Enter; Start-Sleep -Milliseconds 1000
   Key 40; Key 40; Enter
   Shot 'picker'
   Key 39; Enter
   Shot 'item-heal'
   Start-Sleep -Milliseconds 1000
   Enter; Start-Sleep -Milliseconds 1000
   Enter; Start-Sleep -Milliseconds 1000
  } else {
   for($i=0;$i -lt 4;$i++){Enter;Start-Sleep -Milliseconds 1000}
  }
  Shot 'result'
  Enter
  Shot 'exploration'
 } else {
  $beforeRaw=Get-Content (Join-Path $bundle 'save/slot.json') -Raw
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
 if($save.version -ne 2 -or $save.rpg_schema_version -ne 1){throw 'F08 schema not exported'}
 $expectedHp=if($outcome -eq 'victory'){8}else{1}
 $expectedXp=if($outcome -eq 'victory'){12}else{0}
 if($save.rpg.player.hp -ne $expectedHp -or $save.rpg.player.xp_total -ne $expectedXp){throw 'F08 HP or XP mismatch'}
 if($outcome -eq 'victory' -and ($save.inventory.cool_tea -ne 3 -or $save.inventory.admin_staples -ne 2 -or $save.inventory.healing_tonic)){throw 'F08 inventory use/reward mismatch'}
 if($Phase.EndsWith('read') -and (Get-Content (Join-Path $bundle 'save/slot.json') -Raw) -ne $beforeRaw){throw 'F08 restart state changed'}
 if($Phase.EndsWith('write')){
  $proc.Kill($true);$proc.WaitForExit()
 } else {
  Key 40;Key 40;Enter;Key 40;Enter
  Key 40;Key 40;Enter
  if(-not $proc.WaitForExit(5000)){throw 'Native exit button did not quit'}
 }
 $log=$outTask.GetAwaiter().GetResult()+$errTask.GetAwaiter().GetResult()
 $log | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.log")
 if(($proc.ExitCode -ne 0 -and $Phase.EndsWith('read')) -or $log -match '(?im)(ERROR:|SCRIPT ERROR|WARNING:.*leak)'){throw 'Exported runtime reported an error'}
 @{phase=$Phase;forced_after_save=$Phase.EndsWith('write');exit_code=$proc.ExitCode;native_keyboard=$true;exe=$info.FileName;exe_sha256=(Get-FileHash $info.FileName).Hash;pck_sha256=(Get-FileHash (Join-Path $bundle "OffDutyPermit.pck")).Hash;save=$save} | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.json")
 Write-Output "PASS native exported $Phase"
} finally {
 if(-not $proc.HasExited){$proc.Kill($true);$proc.WaitForExit()}
}
