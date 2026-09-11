param(
    [string]$GodotPath = $env:GODOT_BIN,
    [ValidateSet('F01','F02','F03')][string]$BranchId = 'F03',
    [int]$TimeoutSeconds = 90
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
if (-not $GodotPath) { $GodotPath = (Get-Command godot -ErrorAction Stop).Source }
$GodotPath = (Resolve-Path -LiteralPath $GodotPath).Path
$logDir = Join-Path $projectRoot "artifacts/$BranchId"
New-Item $logDir -ItemType Directory -Force | Out-Null
$stages = @(
    @{Name='import'; Args=@('--headless','--path',$projectRoot,'--import')},
    @{Name='tests'; Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/run_tests.gd','--',"--feature=$BranchId")},
    @{Name='smoke'; Args=@('--headless','--path',$projectRoot,'--quit-after','180')}
)
if ($BranchId -eq 'F03') { $stages += @{Name='exit'; Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/exit_tests.gd')} }
$results = @()
foreach ($stage in $stages) {
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $GodotPath
    $info.WorkingDirectory = $projectRoot
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    foreach ($arg in $stage.Args) { $info.ArgumentList.Add($arg) }
    $proc = [System.Diagnostics.Process]::new()
    $proc.StartInfo = $info
    [void]$proc.Start()
    $stdout = $proc.StandardOutput.ReadToEndAsync()
    $stderr = $proc.StandardError.ReadToEndAsync()
    $timedOut = -not $proc.WaitForExit($TimeoutSeconds * 1000)
    if ($timedOut) { $proc.Kill($true); $proc.WaitForExit() }
    $code = $proc.ExitCode
    $output = $stdout.GetAwaiter().GetResult() + $stderr.GetAwaiter().GetResult()
    $output | Set-Content (Join-Path $logDir ($stage.Name + '.log')) -Encoding utf8
    $ok = -not $timedOut -and $code -eq 0 -and $output -notmatch '(?im)(SCRIPT ERROR|ERROR:|Parse Error|FAIL |WARNING:.*leak)'
    if ($stage.Name -eq 'exit' -and $output -notmatch 'EXIT_BUTTON_ARMED') { $ok = $false }
    if ($stage.Name -eq 'tests' -and $output -notmatch 'SUMMARY passed=[1-9][0-9]* failed=0') { $ok = $false }
    $results += [pscustomobject]@{stage=$stage.Name; exit_code=$code; timed_out=$timedOut; status=$(if($ok){'PASS'}else{'FAIL'}); command=($stage.Args -join ' ')}
    Write-Output ($results[-1] | ConvertTo-Json -Compress)
    if (-not $ok) { Write-Output $output }
    $proc.Dispose()
}
$results | ConvertTo-Json | Set-Content (Join-Path $logDir 'summary.json') -Encoding utf8
if (@($results | Where-Object status -eq 'FAIL').Count) { exit 1 }
exit 0
