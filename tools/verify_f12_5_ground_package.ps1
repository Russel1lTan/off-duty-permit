param([string]$BranchId="F12_5")
$Phase="ground-review"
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
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int command);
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
 Enter;TrackSpawn 110 588
 Key 39 180;Shot 'arrow-right'
 Key 37 180;Shot 'arrow-left'
 [GameKeys]::keybd_event(87,[byte][GameKeys]::MapVirtualKey(87,0),0,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 80
 [void][GameKeys]::ShowWindow($proc.MainWindowHandle,6)
 Start-Sleep -Milliseconds 250
 [void][GameKeys]::ShowWindow($proc.MainWindowHandle,9)
 [void][GameKeys]::SetForegroundWindow($proc.MainWindowHandle)
 [GameKeys]::keybd_event(87,[byte][GameKeys]::MapVirtualKey(87,0),2,[UIntPtr]::Zero)
 Start-Sleep -Milliseconds 300
 Shot 'focus-paused'
 Key 27;Shot 'focus-resumed'
 Start-Sleep -Milliseconds 750;Shot 'focus-still'
 $one=Join-Path $root "artifacts/$BranchId/package-$Phase-focus-resumed.png"
 $two=Join-Path $root "artifacts/$BranchId/package-$Phase-focus-still.png"
 if((Get-FileHash $one).Hash -ne (Get-FileHash $two).Hash){throw 'Visible frame changed after input release/focus recovery'}
 # Restart via UI to use exact entry coordinate for the following physical route.
 Key 27;Key 40;Key 40;Enter;Key 40;Enter;Enter;TrackSpawn 110 588
 GoX 470;GoY 516;GoX 586;Shot 'table-behind'
 GoX 470;GoY 610;GoX 586;Shot 'table-front'
 GoX 1202;GoY 475;Interact;TrackSpawn 140 580
 StreetOffice;Shot 'office-arrived';OfficeStreet;Shot 'street-returned'
 GoY 510;GoX 1038;Shot 'guard-behind'
 GoX 1090;GoY 602;GoX 1038;Shot 'guard-front'
 GoX 1180;GoY 475;Key 69;Shot 'exit-blocked';Key 27
 SaveAndTitle;QuitTitle
 if(-not $proc.WaitForExit(5000)){throw 'Native ground review exit failed'}
 $save=Get-Content (Join-Path $bundle 'save/slot.json') -Raw | ConvertFrom-Json
 if($save.gate_resolved -or $save.quest_completed -or $save.rpg.player.xp_total -ne 0){throw 'Walking bypassed original gate rules'}
 $log=$outTask.GetAwaiter().GetResult()+$errTask.GetAwaiter().GetResult()
 $log | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.log")
 if($proc.ExitCode -ne 0 -or $log -match '(?im)(ERROR:|SCRIPT ERROR|WARNING:.*leak)'){throw 'Ground review runtime error'}
 @{phase=$Phase;exit_code=$proc.ExitCode;native_keyboard=$true;actual_focus_loss=$true;identical_idle_captures=$true;exe_sha256=(Get-FileHash $info.FileName).Hash;pck_sha256=(Get-FileHash (Join-Path $bundle 'OffDutyPermit.pck')).Hash} | ConvertTo-Json | Set-Content (Join-Path $root "artifacts/$BranchId/native-$Phase.json")
 Write-Output 'PASS native F12.5 ground review'
} finally {
 if(-not $proc.HasExited){Shot 'failure';$proc.Kill($true);$proc.WaitForExit()}
}
