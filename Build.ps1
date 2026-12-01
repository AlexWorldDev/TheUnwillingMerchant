$ErrorActionPreference = 'Stop'
$projectDirectory = $PSScriptRoot
$godotExecutable = Join-Path $projectDirectory 'Tools\Godot\Godot_v4.7.2-stable_win64_console.exe'
New-Item -ItemType Directory -Force -Path (Join-Path $projectDirectory 'build') | Out-Null
& $godotExecutable --headless --path $projectDirectory --editor --import --quit
if ($LASTEXITCODE -ne 0) { throw 'Godot import failed.' }
& $godotExecutable --headless --path $projectDirectory --export-release Windows
if ($LASTEXITCODE -ne 0) { throw 'Windows export failed.' }
