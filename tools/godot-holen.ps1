# Laedt Godot 4.8 nach .werkzeuge\ und gibt den Pfad aus
$ErrorActionPreference = "Stop"
$ziel = Join-Path (Split-Path $PSScriptRoot -Parent) ".werkzeuge"
New-Item -ItemType Directory -Force $ziel | Out-Null
$exe = Join-Path $ziel "Godot_v4.8-stable_win64_console.exe"
if (-not (Test-Path $exe)) {
  $zip = Join-Path $ziel "g.zip"
  Invoke-WebRequest "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip" -OutFile $zip
  Expand-Archive $zip $ziel -Force
  Remove-Item $zip
}
Write-Output $exe
