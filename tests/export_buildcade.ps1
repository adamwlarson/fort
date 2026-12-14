param([string]$Godot = '.tools/godot45/Godot_v4.5.2-stable_win64_console.exe')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$folder = Join-Path $root 'build/Buildcade'
New-Item -ItemType Directory -Force -Path $folder | Out-Null
if (-not [IO.Path]::IsPathRooted($Godot)) { $Godot = Join-Path $root $Godot }
$exe = Join-Path $folder 'Fort.exe'
& $Godot --headless --path $root --export-release 'Windows Desktop' $exe
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $exe)) { throw 'Fort export failed.' }
Copy-Item -LiteralPath (Join-Path $root 'platform/buildcade.json') -Destination $folder
Write-Output "Buildcade test export ready at $folder"