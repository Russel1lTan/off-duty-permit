param(
    [string]$GodotPath = $env:GODOT_BIN,
    [ValidateSet('F01','F02','F03','F04','F05','F06','F07','F08','F09','F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')][string]$BranchId = 'F08',
    [int]$TimeoutSeconds = 90
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
if (-not $GodotPath) { $GodotPath = (Get-Command godot -ErrorAction Stop).Source }
$GodotPath = (Resolve-Path -LiteralPath $GodotPath).Path
$isAuthoring = $BranchId -in @('F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')
$feature = if ($isAuthoring -or $BranchId -in @('F12.5','F12_5')) { 'F12.5' } else { $BranchId }
$artifactId = if ($BranchId -in @('F12.6C','F12_6C')) { 'F12_6C' } elseif ($BranchId -in @('F12.6B','F12_6B')) { 'F12_6B' } elseif ($isAuthoring) { 'F12_6A' } elseif ($feature -eq 'F12.5') { 'F12_5' } else { $BranchId }
$logDir = Join-Path $projectRoot "artifacts/$artifactId"
New-Item $logDir -ItemType Directory -Force | Out-Null
$stages = @(
    @{Name='import'; Args=@('--headless','--path',$projectRoot,'--import')},
    @{Name='tests'; Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/run_tests.gd','--',"--feature=$feature")},
    @{Name='smoke'; Args=@('--headless','--path',$projectRoot,'--quit-after','180')}
)
if ($BranchId -in @('F03','F04','F05','F06','F07','F08','F09','F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) { $stages += @{Name='exit'; Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/exit_tests.gd')} }
if ($BranchId -in @('F04','F05','F06','F07','F08','F09','F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) {
    $testScope = "res://artifacts/F04/cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($checkpoint in @('before','open','form','permit','sign','gate')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-$checkpoint-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/save_process.gd','--',$phase,$checkpoint,"$testScope/$checkpoint")}
        }
    }
    $stages += @{Name='cross-title-exit';Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/save_process.gd','--','title_exit','before',"$testScope/empty")}
}
if ($BranchId -in @('F06','F07','F08','F09','F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) {
    $battleScope = "res://artifacts/F06/cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($outcome in @('victory','defeat')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-battle-$outcome-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/battle_process.gd','--',$phase,$outcome,"$battleScope/$outcome")}
        }
    }
}
if ($BranchId -in @('F08','F09','F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) {
    $legacyScope = "res://artifacts/F08/legacy-cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($fixture in @('before','victory')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-legacy-$fixture-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/f08_legacy_process.gd','--',$phase,$fixture,"$legacyScope/$fixture")}
        }
    }
}
if ($BranchId -in @('F09','F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) {
    $gearScope = "res://artifacts/F09/cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($checkpoint in @('equipment','f08')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-f09-$checkpoint-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/f09_process.gd','--',$phase,$checkpoint,"$gearScope/$checkpoint")}
        }
    }
}
if ($BranchId -in @('F10','F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) {
    $growthScope = "res://artifacts/F10/cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($checkpoint in @('growth','f09')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-f10-$checkpoint-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/f10_process.gd','--',$phase,$checkpoint,"$growthScope/$checkpoint")}
        }
    }
}
if ($BranchId -in @('F11','F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) {
    $checkScope = "res://artifacts/F11/cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($checkpoint in @('checks','f10')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-f11-$checkpoint-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/f11_process.gd','--',$phase,$checkpoint,"$checkScope/$checkpoint")}
        }
    }
}
if ($BranchId -in @('F12','F12.5','F12_5','F12.6A','F12_6A','F12.6B','F12_6B','F12.6C','F12_6C')) {
    $statusScope = "res://artifacts/F12/cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($checkpoint in @('statuses','f11')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-f12-$checkpoint-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/f12_process.gd','--',$phase,$checkpoint,"$statusScope/$checkpoint")}
        }
    }
}
if ($feature -eq 'F12.5') {
    $groundScope = "res://artifacts/F12_5/cross-$([Guid]::NewGuid().ToString('N'))"
    foreach ($room in @('tavern','street','office')) {
        foreach ($phase in @('write','read')) {
            $stages += @{Name="cross-ground-$room-$phase";Args=@('--headless','--path',$projectRoot,'--fixed-fps','60','--script','res://tests/f12_5_process.gd','--',$phase,$room,"$groundScope/$room")}
        }
    }
    foreach ($fps in @('30','120')) {
        $stages += @{Name="ground-fps-$fps";Args=@('--headless','--path',$projectRoot,'--fixed-fps',$fps,'--script','res://tests/f12_5_fps.gd')}
    }
}
$results = @()
if ($isAuthoring) { $stages += @{Name='authoring';Args=@('--headless','--path',$projectRoot,'--script','res://tests/content_tools/test_f126a.gd')} }
if ($artifactId -in @('F12_6B','F12_6C')) { $stages += @{Name='dialogue-authoring';Args=@('--headless','--path',$projectRoot,'--script','res://tests/content_tools/test_f126b.gd')} }
if ($artifactId -eq 'F12_6C') { $stages += @{Name='combat-authoring';Args=@('--headless','--path',$projectRoot,'--script','res://tests/content_tools/test_f126c.gd')} }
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
    if ($stage.Name -like 'cross-*' -and $output -notmatch 'CROSS_EXIT_ARMED') { $ok = $false }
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
