# Pass -Capture to rebuild the raw frames in a single window at a time.
# Angles are in radians. Movement of wings, growth and Stillfall is live.
param(
    [switch]$Capture,
    [string]$Godot = "$env:USERPROFILE\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe"
)
$ErrorActionPreference = 'Stop'
$frames = Join-Path $PSScriptRoot '_olivine\iter2'
$project = Join-Path $PSScriptRoot '..\..\godot'
function Save-OlivineSeries([string]$Folder, [string]$List, [switch]$Life) {
    $dest = Join-Path $frames $Folder
    $first = $List.Split(':')[0]
    $switch = if ($Life) { 'life' } else { 'astra_life=none' }
    & $Godot --path $project --resolution 390x844 --position 20,35 --max-fps 60 -s "$PSScriptRoot\olivine_cards.gd" -- save=olivine_iter2 quiet area=0 "reveal=$first" astra=olivine "dest=$dest" "cards=$List" $switch
    if ($LASTEXITCODE) { throw "Could not capture $Folder" }
}
if ($Capture) {
    Save-OlivineSeries deckA '7:0.10:0.10,100:-0.08:0.11,40:0.12:0.12,51:-0.11:0.12,6:0.06:0.13,48:-0.10:0.12,170:0.07:0.16,23:-0.14:0.08,43:-0.09:0.10,11:0.12:0.16,22:0.12:0.13,431:-0.18:0.08,12:0.05:0.14,63:-0.10:0.09,67:0.04:0.10,114:-0.07:0.13,132:0.10:0.13,124:-0.08:0.13'
    Save-OlivineSeries deckB '166:0.06:0.12,301:-0.09:0.12,29:0.05:0.11,92:-0.10:0.12,31:-0.08:0.11,110:0.13:0.08,243:0.11:0.12,260:-0.11:0.09,33:-0.20:0.05,466:0.11:0.09,561:0.06:0.12,245:-0.07:0.09,81:0.10:0.06,73:0.06:0.11,84:-0.22:0.11,145:0.04:0.10,554:0.28:0.07,359:0.22:0.12'
    Save-OlivineSeries deckC '365:0.10:0.04,24:0.08:0.13,26:-0.07:0.10,213:0.1:0.14'
    Save-OlivineSeries grades '100:-0.08:0.11:100,100:-0.08:0.11:80,100:-0.08:0.11:60,100:-0.08:0.11:30'
    Save-OlivineSeries late '260:-0.11:0.09:100:5.4'
    Save-OlivineSeries garden '325:0.08:0.13,46:0.13:0.13:100:3.2' -Life
    $detail = Join-Path $frames 'detail'
    & $Godot --path $project --resolution 400x400 --position 20,35 --max-fps 60 -s "$PSScriptRoot\olivine_view.gd" -- $detail 1180 170:0.14:0.13 1 plain
    if ($LASTEXITCODE) { throw 'Could not render the studio detail' }
}

# Copy the card rectangle without rescaling its pixels. Panels with extra
# lines of badges are taller. Ignore only the mine UI surrounding a panel.
Add-Type -AssemblyName System.Drawing
$w = 2370
$left = 56
$right = $w - $left
$panel = 356
$pair = 726
$txt = [Drawing.ColorTranslator]::FromHtml('#f4eddd')
$accent = [Drawing.ColorTranslator]::FromHtml('#d4df8a')
$gold = [Drawing.ColorTranslator]::FromHtml('#dbb782')
$muted = [Drawing.ColorTranslator]::FromHtml('#b2b9ae')
$ground = [Drawing.ColorTranslator]::FromHtml('#101614')
$line = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#455044'), 1)
$fmt = [Drawing.StringFormat]::GenericTypographic
function Get-OlivineX([int]$Column) {
    return [int]($left + 766 * [Math]::Floor($Column / 2) + 370 * ($Column % 2))
}
function Write-OlivineText($Label, $X, $Y, $Size, $Color, $Family='Segoe UI Semibold', [switch]$End) {
    $brush = [Drawing.SolidBrush]::new($Color)
    $font = [Drawing.Font]::new($Family, [single]$Size, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
    if ($End) { $X -= $g.MeasureString($Label, $font, 4096, $fmt).Width }
    $g.DrawString($Label, $font, $brush, [Drawing.PointF]::new($X, $Y), $fmt)
    $font.Dispose()
    $brush.Dispose()
}
function Start-OlivineSheet([int]$Height, $Description, $Summary) {
    $script:sheet = [Drawing.Bitmap]::new($w,$Height)
    $script:g = [Drawing.Graphics]::FromImage($sheet)
    $g.Clear($ground)
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    Write-OlivineText 'ASTRA    /    II' $left 31 21 $gold
    Write-OlivineText 'Olivine' ($left - 3) 53 76 $txt 'Georgia'
    Write-OlivineText $Description $right 49 34 $txt -End
    Write-OlivineText $Summary $right 101 23 $muted 'Segoe UI' -End
    $script:cursor = 168
}
function Add-OlivineSection($Title) {
    $g.DrawLine($line, $left, $cursor, $right, $cursor)
    Write-OlivineText $Title $left ($cursor + 12) 21 $accent
    $script:cursor += 60
}
function Add-OlivineLabel([int]$Column,$Title,$Value,[int]$Width=$pair) {
    $x = Get-OlivineX $Column
    Write-OlivineText $Title $x $cursor 26 $txt
    Write-OlivineText $Value ($x + $Width) ($cursor + 5) 22 $gold 'Consolas' -End
}
function Copy-OlivineFrame($Source, $Box, $X, $Y) {
    $slice = $Source.Clone($Box,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g.DrawImageUnscaled($slice, [int]$X, [int]$Y)
    $slice.Dispose()
}
function Add-OlivineCard([int]$Column, [string]$Path, [int]$Lines) {
    $src = [Drawing.Bitmap]::new((Join-Path $frames ($Path+'.png')))
    if ($src.Width -ne 390 -or $src.Height -ne 844) { throw "Bad frame $Path" }
    $box = [Drawing.Rectangle]::new(17, (152-16*$Lines), $panel, (540+32*$Lines))
    Copy-OlivineFrame $src $box (Get-OlivineX $Column) ($cursor + 45)
    $src.Dispose()
}
function Add-OlivinePair($Index, $Title, $First, $Second, [int]$Lines=1) {
    $col = 2*$Index
    $numbers = @($First,$Second) | ForEach-Object { '#' + (($_.Split('/')[-1]) -split '_')[0] }
    Add-OlivineLabel $col $Title ($numbers -join '  /  ')
    Add-OlivineCard $col $First $Lines
    Add-OlivineCard ($col+1) $Second $Lines
}
function Complete-OlivineRow([int]$Lines=1) { $script:cursor += 624 + 32*$Lines }
function Save-OlivineSheet($Name) {
    if ($cursor + 14 -ne $sheet.Height) { throw "Layout mismatch at $cursor" }
    $g.Dispose()
    $sheet.Save((Join-Path $PSScriptRoot $Name),[Drawing.Imaging.ImageFormat]::Png)
    Write-Output "$Name   $($sheet.Width) x $($sheet.Height)"
    $sheet.Dispose()
}

Start-OlivineSheet 5638 '46 game cards' '15 traits in pairs    /    4 conditions    /    1 studio detail'
Add-OlivineSection '01    ORDINARY FINDS'
Add-OlivinePair 0 'Mantle rift' 'deckA/7' 'deckA/100' 0
Add-OlivinePair 1 'Crystal fan' 'deckA/40' 'deckA/51' 0
Add-OlivinePair 2 'Lava bomb' 'deckA/6' 'deckA/48' 0
Complete-OlivineRow 0

Add-OlivineSection '02    SIGNATURE FORM AND GENES'
Add-OlivinePair 0 'Pallasite' 'deckA/170' 'deckA/23'
Add-OlivinePair 1 'Atypical habit' 'deckA/43' 'deckA/11'
Add-OlivinePair 2 'Floater' 'deckA/22' 'deckA/431'
Complete-OlivineRow
Add-OlivinePair 0 'Iris veil' 'deckA/12' 'deckA/63'
Add-OlivinePair 1 'Dendrite' 'deckA/67' 'deckA/114'
Add-OlivinePair 2 'Zoned' 'deckA/132' 'deckA/124'
Complete-OlivineRow
Add-OlivinePair 0 'Rainbow film' 'deckB/166' 'deckB/301'
Add-OlivinePair 1 'Phantom' 'deckB/29' 'deckB/92'
Add-OlivinePair 2 'Druzy' 'deckB/31' 'deckB/110'
Complete-OlivineRow
Add-OlivinePair 0 'Living druse' 'deckB/243' 'late/260_100'
Add-OlivinePair 1 'Stillfall' 'deckB/33' 'deckB/466'
Add-OlivinePair 2 'Hidden horizon' 'deckB/561' 'deckB/245'
Complete-OlivineRow
Add-OlivinePair 0 'Endless whorl' 'deckB/81' 'deckB/73'
Add-OlivinePair 1 'Pressure bloom' 'deckB/84' 'deckB/145'
Add-OlivinePair 2 'Tidal glass' 'deckB/554' 'deckB/359'
Complete-OlivineRow

Add-OlivineSection '03    COMBINATIONS AND LIFE'
Add-OlivinePair 0 'Dendrite combinations' 'deckC/365' 'deckC/24'
Add-OlivinePair 1 'Druzy combinations' 'deckC/26' 'deckC/213'
Add-OlivinePair 2 'Plants and butterflies' 'garden/325_t5' 'garden/46_t8' 2
Complete-OlivineRow 2

Add-OlivineSection '04    CONDITION OF SEED 100 AND METAL DETAIL'
$grades = @(100,80,60,30)
$state = @('Pristine','Fine','Chipped','Damaged')
foreach ($j in 0..3) {
    Add-OlivineLabel $j $state[$j] ("$($grades[$j])%") $panel
    Add-OlivineCard $j ("grades/100_"+$grades[$j]) 0
}
Add-OlivineLabel 4 'Pallasite metal' '#170'
$metal = [Drawing.Bitmap]::new((Join-Path $frames 'detail/170_0.14_0.13.png'))
Copy-OlivineFrame $metal ([Drawing.Rectangle]::new(196,188,$pair,540)) (Get-OlivineX 4) ($cursor + 45)
$metal.Dispose()
Complete-OlivineRow 0
Save-OlivineSheet 'iter2_olivine.png'

Start-OlivineSheet 1646 'Before and after' '6 matching seeds    /    Same viewing angles'
$ids = @(365,63,33,170,81,561)
$old = @('Iron fern','Lily pads','Stillfall','Pallasite','Endless whorl','Buried dawn')
$new = @('Dendrite','Iris veil','Stillfall','Pallasite','Endless whorl','Hidden horizon')
$paths = @('deckC/365','deckA/63','deckB/33','deckA/170','deckB/81','deckB/561')
$original = [Drawing.Bitmap]::new((Join-Path $PSScriptRoot 'final_olivine.png'))
if ($original.Width -ne 2340 -or $original.Height -ne 844) { throw 'Expected six original frames' }
Add-OlivineSection '01    BEFORE'
foreach ($j in 0..5) {
    Add-OlivineLabel $j $old[$j] ("#"+$ids[$j]) $panel
    $lines = if ($j -in 0,5) {2} else {1}
    $box = [Drawing.Rectangle]::new((390*$j+17),(152-16*$lines),$panel,(540+32*$lines))
    Copy-OlivineFrame $original $box (Get-OlivineX $j) ($cursor+45)
}
$original.Dispose()
Complete-OlivineRow 2
Add-OlivineSection '02    AFTER'
foreach ($j in 0..5) {
    Add-OlivineLabel $j $new[$j] ("#"+$ids[$j]) $panel
    Add-OlivineCard $j $paths[$j] 1
}
Complete-OlivineRow
Save-OlivineSheet 'iter2_olivine_before.png'
$line.Dispose()
$fmt.Dispose()
