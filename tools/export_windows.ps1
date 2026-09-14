param([string]$GodotPath='D:/Code/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe', [ValidateSet('F05','F06','F07','F08','F09','F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')][string]$BranchId='F08')
$ErrorActionPreference='Stop'
if ($BranchId -eq 'F12.5') { $BranchId = 'F12_5' }
if ($BranchId -eq 'F12.6A') { $BranchId = 'F12_6A' }
if ($BranchId -eq 'F12.6B') { $BranchId = 'F12_6B' }
if ($BranchId -eq 'F12.6C') { $BranchId = 'F12_6C' }
$root=Split-Path $PSScriptRoot -Parent
$logs=Join-Path $root "artifacts/$BranchId"
$output=Join-Path $root "builds/$BranchId"
New-Item -ItemType Directory -Force $logs,$output | Out-Null
$info=[Diagnostics.ProcessStartInfo]::new()
$info.FileName=$GodotPath
$info.WorkingDirectory=$root
$info.UseShellExecute=$false
$info.CreateNoWindow=$true
$info.RedirectStandardOutput=$true
$info.RedirectStandardError=$true
foreach($arg in @('--headless','--path',$root,'--export-release','Windows Desktop',(Join-Path $output 'OffDutyPermit.exe'))) {$info.ArgumentList.Add($arg)}
$process=[Diagnostics.Process]::Start($info)
$stdout=$process.StandardOutput.ReadToEndAsync()
$stderr=$process.StandardError.ReadToEndAsync()
$timeout=-not $process.WaitForExit(180000)
if($timeout){$process.Kill($true);$process.WaitForExit()}
$text=$stdout.GetAwaiter().GetResult()+$stderr.GetAwaiter().GetResult()
$text | Set-Content (Join-Path $logs 'export.log')
$result=@{exit_code=$process.ExitCode;timed_out=$timeout;exe=(Join-Path $output 'OffDutyPermit.exe')}
$result | ConvertTo-Json | Set-Content (Join-Path $logs 'export-summary.json')
if($timeout -or $process.ExitCode -ne 0 -or $text -match '(?im)(ERROR:|SCRIPT ERROR|Parse Error)'){throw "Export failed; see export.log"}
Copy-Item (Join-Path $root 'licenses') $output -Recurse -Force
Copy-Item (Join-Path $root "release/README.txt"),(Join-Path $root "release/Start-Portable.cmd") $output -Force
Write-Output ($result | ConvertTo-Json -Compress)

