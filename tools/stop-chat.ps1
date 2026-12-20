# Disconnect only this project's reverse mapping and relay. Leave Ollama running.
[CmdletBinding()]
param(
  [string]$Device = '',
  [string]$DevEcoHome = 'D:\tools\Huawei\DevEco Studio'
)
$ErrorActionPreference = 'Stop'
$hdc = Join-Path $DevEcoHome 'sdk\default\openharmony\toolchains\hdc.exe'
if (!(Test-Path -LiteralPath $hdc)) { $hdc = (Get-Command hdc.exe).Source }
$pattern = '^(\S+)\s+tcp:18763\s+tcp:18763\s+\[Reverse\]'
$devices = @(& $hdc fport ls | ForEach-Object { if ($_.Trim() -match $pattern) { $Matches[1] } })
if (!$Device -and $devices.Count -gt 1) { throw 'Specify -Device with its hdc serial.' }
if (!$Device -and $devices.Count -eq 1) { $Device = $devices[0] }
if ($Device -and $devices -contains $Device) {
  & $hdc -t $Device fport rm tcp:18763 tcp:18763
}
if ((& $hdc fport ls) -match 'tcp:18763\s+tcp:18763\s+\[Reverse\]') {
  Write-Output 'An active device still uses this relay. Leaving it running.'
  return
}

$listener = Get-NetTCPConnection -LocalAddress 127.0.0.1 -LocalPort 18763 -State Listen -ErrorAction SilentlyContinue
if (!$listener) { Write-Output 'Relay already stopped.'; return }
$processInfo = Get-CimInstance Win32_Process -Filter "ProcessId=$($listener.OwningProcess)"
if ($processInfo.Name -ne 'node.exe' -or $processInfo.CommandLine -notmatch '\sserver/chat\.mjs\s*$') {
  throw 'Unknown process on port 18763. Leaving it running.'
}
$relay = Invoke-RestMethod 'http://127.0.0.1:18763/health' -TimeoutSec 3
if ($relay.service -ne 'sky-diary') { throw 'Unrecognized service. Leaving it running.' }
Stop-Process -Id $processInfo.ProcessId
Write-Output 'Sky Diary relay stopped.'
