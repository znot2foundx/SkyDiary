# Launch the local-only relay and set up device -> PC loopback forwarding.
[CmdletBinding()]
param(
  [string]$Device = '',
  [string]$DevEcoHome = 'D:\tools\Huawei\DevEco Studio',
  [string]$Model = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$node = Join-Path $DevEcoHome 'tools\node\node.exe'
$hdc = Join-Path $DevEcoHome 'sdk\default\openharmony\toolchains\hdc.exe'
if (!(Test-Path -LiteralPath $node)) { $node = (Get-Command node.exe).Source }
if (!(Test-Path -LiteralPath $hdc)) { $hdc = (Get-Command hdc.exe).Source }
if ($Model -match 'cloud') { throw 'Only local models are supported.' }
function Get-SkyModels {
  try { return Invoke-RestMethod 'http://127.0.0.1:11434/api/tags' -TimeoutSec 3 } catch { return $null }
}
function Get-SkyRelay {
  try { return Invoke-RestMethod 'http://127.0.0.1:18763/health' -TimeoutSec 3 } catch { return $null }
}
$tags = Get-SkyModels
if (!$tags) {
  $ollama = (Get-Command ollama.exe).Source
  Start-Process -FilePath $ollama -ArgumentList 'serve' -WindowStyle Hidden
  for ($i = 0; $i -lt 15 -and !$tags; $i++) {
    Start-Sleep -Milliseconds 500
    $tags = Get-SkyModels
  }
}
if (!$tags) { throw 'Ollama unavailable on 127.0.0.1:11434.' }
$relay = Get-SkyRelay
$localModels = @($tags.models | Where-Object {
  $_.name -and $_.name -notmatch 'cloud' -and !$_.remote_host -and !$_.remote_model
} | ForEach-Object { $_.name })
if (!$Model) {
  # Reconnect to the running local relay. A fresh start works with other
  # installed Ollama chat models even if neither previous preset is present.
  if ($relay.service -eq 'sky-diary') { $Model = $relay.model }
  elseif ($env:SKY_MODEL) { $Model = $env:SKY_MODEL.Trim() }
  else {
    $Model = @('qwen3:4b', 'qwen:4b') + $localModels | Where-Object {
      $localModels -contains $_ -and $_ -notmatch 'embed|rerank'
    } | Select-Object -First 1
  }
}
if (!$Model -or $localModels -notcontains $Model) {
  throw 'Choose an installed local Ollama chat model with -Model. Check ollama list.'
}
if (!$Device) {
  $targets = @(& $hdc list targets | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^\[' })
  if ($targets.Count -ne 1) { throw 'Start one emulator or specify -Device with its hdc serial.' }
  $Device = $targets[0]
}
if (!$relay) {
  $previous = $env:SKY_MODEL
  try {
    $env:SKY_MODEL = $Model
    $proc = Start-Process -FilePath $node -ArgumentList 'server/chat.mjs' -WorkingDirectory $root -PassThru -WindowStyle Hidden
  } finally {
    $env:SKY_MODEL = $previous
  }
  Start-Sleep -Milliseconds 850
  $relay = Get-SkyRelay
  if ($proc.HasExited -or !$relay) { throw 'Cannot start relay. Check TCP port 18763.' }
  Write-Output "Sky Diary relay PID $($proc.Id)"
}
if ($relay.service -ne 'sky-diary' -or $relay.model -ne $Model) {
  throw 'A different service or model is already using port 18763.'
}
if ($relay.writingVersion -ne 3 -or $relay.atmosphereVersion -ne 7) {
  throw 'Older Sky Diary service detected. Run tools/stop-chat.ps1, then start-chat.ps1 again.'
}
$pattern = [regex]::Escape($Device) + '\s+tcp:18763\s+tcp:18763\s+\[Reverse\]'
if (!((& $hdc fport ls) -match $pattern)) {
  & $hdc -t $Device rport tcp:18763 tcp:18763
}
if (!((& $hdc fport ls) -match $pattern)) { throw 'Cannot set up hdc reverse port.' }
Write-Output "Ready: $Device -> 127.0.0.1:18763 -> $Model"
