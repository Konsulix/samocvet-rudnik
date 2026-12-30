# Snapshot of an Astra specimen in the game's own card.
#   powershell -File art/astra/shot.ps1 <name> <seed> <out.png> [after_s] [callouts]
# <name> = res://godot/scripts/astra/<name>.gd ; out.png is written as an absolute path.
param([string]$name, [int]$seed, [string]$out, [double]$after = 12, [string]$callouts = "")
$ErrorActionPreference = 'Continue'
$G = Join-Path $env:USERPROFILE 'Desktop\godot\Godot_v4.7.2-stable_win64_console.exe'
$proj = Join-Path $PSScriptRoot '..\..\godot'
$tmp = "user://astra_shot_$name.png"
$args2 = @('--path', $proj, '--resolution', '390x844', '--', "save=astra_t_$name", 'quiet', 'area=0', "reveal=$seed", "astra=$name", "shot=$tmp", "after=$after")
if ($callouts -ne "") { $args2 += 'callouts=1' }
& $G @args2 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match 'ERROR|SCRIPT|astra' } | ForEach-Object { Write-Output $_ }
$src = Join-Path $env:APPDATA 'Godot\app_userdata\Gemcore\' | Join-Path -ChildPath "astra_shot_$name.png"
Copy-Item $src $out -Force
Write-Output "saved $out"
