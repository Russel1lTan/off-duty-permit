param([string]$Target,[string]$Source)
$ErrorActionPreference="Stop"
$before=(Get-Item -LiteralPath $Target).LastWriteTimeUtc
[IO.File]::WriteAllBytes($Target,[IO.File]::ReadAllBytes($Source))
(Get-Item -LiteralPath $Target).LastWriteTimeUtc=$before
if((Get-Item -LiteralPath $Target).LastWriteTimeUtc -ne $before){throw "mtime changed"}
Write-Output "SAME_MTIME_CONFIRMED"
