# Astra's finds in the game's inventory (test save astra_inv): powershell -File art/astra/inv.ps1
$G = Join-Path $env:USERPROFILE 'Desktop\godot\Godot_v4.7.2-stable_win64_console.exe'
$proj = Join-Path $PSScriptRoot '..\..\godot'
& $G --path $proj --resolution 390x844 -- save=astra_inv quiet screen=stones astra_inv 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match 'SCRIPT ERROR|Parse Error|ERROR' }
