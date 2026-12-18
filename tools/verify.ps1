# Run from Windows PowerShell or PowerShell 7. Uses this process's environment only.
[CmdletBinding()]
param([string]$DevEcoHome = 'D:\tools\Huawei\DevEco Studio')

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$oldPath = $env:Path
$oldSdk = $env:DEVECO_SDK_HOME
$oldJava = $env:JAVA_HOME
Push-Location -LiteralPath $root
try {
    $env:DEVECO_SDK_HOME = Join-Path $DevEcoHome 'sdk'
    $env:JAVA_HOME = Join-Path $DevEcoHome 'jbr'
    $env:Path = "$DevEcoHome\tools\node;$DevEcoHome\tools\ohpm\bin;$DevEcoHome\tools\hvigor\bin;$env:JAVA_HOME\bin;$oldPath"
    & "$DevEcoHome\tools\ohpm\bin\ohpm.bat" install
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }
    & "$DevEcoHome\tools\node\node.exe" --test server/chat.test.mjs
    if ($LASTEXITCODE -ne 0) { throw 'Chat relay tests failed.' }
    foreach ($task in 'test','assembleHap') {
        & "$DevEcoHome\tools\hvigor\bin\hvigorw.bat" --mode module -p module=entry@default -p product=default -p buildMode=debug $task --no-daemon
        if ($LASTEXITCODE -ne 0) { throw "Hvigor task failed: $task" }
        if ($task -eq 'test') {
            $results = Get-Content -LiteralPath 'entry\.test\default\intermediates\test\coverage_data\test_result.txt'
            $summary = $results | Select-String 'Tests run:' | Select-Object -Last 1
            if (!$summary -or $summary.Line -notmatch 'Tests run: [1-9]\d*, Failure: 0, Error: 0, Pass: [1-9]\d*') {
                throw 'Check Hypium results.'
            }
            Write-Output $summary.Line
        }
    }
    Get-ChildItem -LiteralPath 'entry\build\default\outputs\default' -Filter '*.hap' | Select-Object FullName,Length
} finally {
    $env:Path = $oldPath
    $env:DEVECO_SDK_HOME = $oldSdk
    $env:JAVA_HOME = $oldJava
    Pop-Location
}
