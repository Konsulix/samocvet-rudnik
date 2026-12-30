# Examples from the worktree root
# powershell -File art/astra/proval/fern/study.ps1 "1,2,3" plume 600
# powershell -File art/astra/proval/fern/study.ps1 1 turn 720 "0,50,86,145,180"
param(
    [string]$Seeds = '1,2,3',
    [string]$Label = 'studio',
    [int]$Size = 650,
    [string]$Yaw = '0',
    [double]$Pitch = 12.0,
    [double]$Zoom = 1.0
)
$G = Join-Path $env:USERPROFILE 'Desktop\godot\Godot_v4.7.2-stable_win64_console.exe'
$studio = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\studio.gd')).Path
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..\..\godot')).Path
$dir = Join-Path $PSScriptRoot 'tmp'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$out = Join-Path $dir ($Label + '_@_%.png')
& $G --path $project --resolution 96x96 --position 20,30 -s $studio -- fern $Seeds $out $Size $Yaw $Pitch $Zoom portrait 2>&1 |
    ForEach-Object { "$_" } |
    Where-Object { $_ -match 'STUDIO|[Ee]rror|SCRIPT|WARNING|fern|^E +[0-9]|^ +[0-9]+:|^ *-->' }
exit $LASTEXITCODE
