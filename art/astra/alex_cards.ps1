# Each launch uses the existing real game card. No edits to the adapter.
# e.g. powershell -File art/astra/alex_cards.ps1 -Seeds 11,4 -Callouts -Blend
param(
    [Parameter(Mandatory=$true)][string]$Seeds,
    [string]$OutDir = (Join-Path $PSScriptRoot '_alex\cards'),
    [switch]$Callouts,
    [switch]$Blend,
    [double]$Settle = 10.0
)
$G = Join-Path $env:USERPROFILE 'Desktop\godot\Godot_v4.7.2-stable_win64_console.exe'
$project = Join-Path $PSScriptRoot '..\..\godot'
$lens = Join-Path $PSScriptRoot 'alex_card.gd'
$dest = (New-Item -ItemType Directory -Force -Path $OutDir).FullName
foreach ($value in $Seeds.Split(',')) {
    $id = [int]$value
    $prefix = Join-Path $dest "$id"
    $options = @('--path', $project, '--audio-driver', 'Dummy', '--resolution', '390x844', '--script', $lens,
        '--', 'save=astra_t', 'quiet', 'area=0', "reveal=$id", 'astra=alexandrite', 'after=45',
        "alex_out=$prefix", "settle=$Settle")
    if ($Callouts) { $options += 'callouts=1' }
    if ($Blend) { $options += 'blend=1' }
    $output = & $G @options 2>&1 | ForEach-Object { "$_" }
    $output | Set-Content -LiteralPath "$prefix.txt" -Encoding UTF8
    $output | Select-String 'ALEX_CARD|SCRIPT ERROR|SHADER ERROR'
    if ($LASTEXITCODE -ne 0 -or !($output -match 'ALEX_CARD lamp OK')) {
        throw "Card $id failed, see $prefix.txt"
    }
}
