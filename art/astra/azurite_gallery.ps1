# Rebuild the two native-size contact sheets. Run -Capture after Godot's
# initial import to get fresh Reveal screenshots. Frames of moving genes vary.
param(
    [switch]$Capture,
    [string]$Source = (Join-Path $PSScriptRoot '_azurite/cards'),
    [string]$Destination = $PSScriptRoot
)
$ErrorActionPreference = 'Stop'
$final = '11:100:-19:12,404:100:18:13,35:100:18:13,150,51:100:12:9,41'.Split(',')
$groups = @(
    @('Azurite sun',      '+109,41'),
    @("Mistress' spindle",'+23,108'),
    @('Atypical habit',   '+36,241'),
    @('Imperial indigo',  '+56,428'),
    @('Prussian azure',   '+104,419'),
    @('Malachite',        '+18,122'),
    @('Blue hour',        '+394,67'),
    @('Indigo spring',    '+115,187'),
    @('Sky loom',         '+414,749'),
    @('Rainbow film',     '+35,382'),
    @('Zoned',            '+7,175'),
    @('Druzy coat',       '+211,406'),
    @('Limonite stains',  '+404,28'),
    @('Four genes',       '11,153'),
    @('Five genes',       '125,71'),
    @('Pristine',         '3:100'),
    @('Fine',             '3:77'),
    @('Chipped',          '3:57'),
    @('Damaged',          '3:32'),
    @('Natural growth',   'r46'),
    @('Full growth',      'l30')
)
$catalog = @()
foreach ($group in $groups) { $catalog += $group[1].Split(',') }
if ($catalog.Count -ne 36 -or $final.Count -ne 6) { throw 'Unexpected number of cards' }
if ($Capture) {
    $game = Join-Path $PSScriptRoot '../../godot'
    $godot = Join-Path $env:USERPROFILE 'Desktop/godot/Godot_v4.7.2-stable_win64_console.exe'
    $driver = Join-Path $PSScriptRoot 'azurite_cards.gd'
    $queue = ($final + $catalog | Select-Object -Unique) -join ','
    & $godot --path $game --resolution 390x844 --position 80,80 --max-fps 60 -s $driver -- save=azurite_gallery quiet area=1 reveal=3 sid=azurite kind=crystal astra=azurite "dest=$Source" "list=$queue"
    if ($LASTEXITCODE -ne 0) { throw 'A game card failed' }
}

Add-Type -AssemblyName System.Drawing
function Add-AzuriteCard([System.Drawing.Graphics]$Canvas, [string]$Tag, [int]$X, [int]$Y) {
    $path = Join-Path $Source ($Tag.Replace(':','_') + '.png')
    $pic = [System.Drawing.Image]::FromFile($path)
    try {
        if ($pic.Width -ne 390 -or $pic.Height -ne 844) { throw "Invalid size for $path" }
        $Canvas.DrawImageUnscaled($pic,$X,$Y)
    } finally { $pic.Dispose() }
}

# Keep the whole game screen, including its mine backdrop, badges and price.
$strip = [System.Drawing.Bitmap]::new(2340,844)
$draw = [System.Drawing.Graphics]::FromImage($strip)
try {
    for ($i=0; $i -lt 6; $i++) { Add-AzuriteCard $draw $final[$i] (390*$i) 0 }
    $strip.Save((Join-Path $Destination 'final_azurite.png'), [System.Drawing.Imaging.ImageFormat]::Png)
} finally { $draw.Dispose(); $strip.Dispose() }

# Only the headings and seed numbers live outside the screenshots.
$height = 58
$page = [System.Drawing.Bitmap]::new(2340,(6*(844+$height)))
$draw = [System.Drawing.Graphics]::FromImage($page)
$draw.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$title = [System.Drawing.Font]::new('Segoe UI Semibold',24,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$index = [System.Drawing.Font]::new('Consolas',20,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$text = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(242,229,199))
$id = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(187,203,230))
$edge = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(195,153,87))
$band = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(18,30,49))
$end = [System.Drawing.StringFormat]::new()
$end.Alignment = [System.Drawing.StringAlignment]::Far
$end.LineAlignment = [System.Drawing.StringAlignment]::Center
try {
    $draw.Clear([System.Drawing.Color]::FromArgb(11,21,35))
    $i=0
    foreach ($group in $groups) {
        $x = ($i%6)*390
        $y = [int][math]::Floor($i/6)*(844+$height)
        $tags = $group[1].Split(',')
        if ($i%6 -in @(2,3)) { $draw.FillRectangle($band,$x,$y,($tags.Length*390),$height) }
        $draw.FillRectangle($edge,$x+16,$y+16,3,26)
        $draw.DrawString($group[0],$title,$text,($x+29),($y+12))
        foreach ($tag in $tags) {
            $parts = $tag.Split(':')
            $label = '#' + ($parts[0] -replace '^[+rl]+','')
            if ($parts.Length -eq 2) { $label += ' / ' + $parts[1] }
            $box = [System.Drawing.RectangleF]::new($x,$y,370,$height)
            $draw.DrawString($label,$index,$id,$box,$end)
            Add-AzuriteCard $draw $tag $x ($y+$height)
            $x+=390
            $i++
        }
    }
    $page.Save((Join-Path $Destination 'genes_azurite.png'),[System.Drawing.Imaging.ImageFormat]::Png)
} finally {
    foreach ($obj in @($end,$band,$edge,$id,$text,$index,$title,$draw,$page)) { $obj.Dispose() }
}
