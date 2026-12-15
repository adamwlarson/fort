param(
    [Parameter(Mandatory=$true)][string]$BuildcadePath,
    [string]$Go = 'go',
    [string]$Executable = 'build/Buildcade/Fort.exe'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$launcher = (Resolve-Path -LiteralPath (Join-Path $BuildcadePath 'launcher')).Path
$exe = (Resolve-Path -LiteralPath (Join-Path $root $Executable)).Path
if (-not (Test-Path (Join-Path $BuildcadePath 'node_modules/express'))) { throw 'Install the Buildcade test dependencies first.' }
if (-not (Test-Path (Join-Path $BuildcadePath 'tests/relay-fixture.js'))) { throw 'Missing the Buildcade relay fixture.' }
$oldExe = $env:BUILDCADE_FORT_TEST_EXE
$oldDriver = $env:FORT_MENU_DRIVER
try {
    $env:BUILDCADE_FORT_TEST_EXE = $exe
    $env:FORT_MENU_DRIVER = Join-Path $PSScriptRoot 'buildcade_driver.gd'
    # Supply the extra Go test without editing the launcher checkout.
    $overlay = Join-Path $root 'build/fort_relay_overlay.json'
    $files = @{}
    $files[(Join-Path $launcher 'fort_menu_test.go')] = Join-Path $PSScriptRoot 'relay/fort_menu_test.go'
    [IO.File]::WriteAllText($overlay, (@{Replace=$files} | ConvertTo-Json))
    & $Go -C $launcher test -overlay $overlay -count=1 -timeout=320s -v -run '^(TestServices|TestFortMenu|TestFortInvite)$'
    if ($LASTEXITCODE -ne 0) { throw "Fort relay test failed ($LASTEXITCODE)" }
} finally {
    $env:BUILDCADE_FORT_TEST_EXE = $oldExe
    $env:FORT_MENU_DRIVER = $oldDriver
}
