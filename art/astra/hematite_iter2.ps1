# Build the two plates from hematite_cards.gd captures. Supply the output
# directory of the three vol* sessions and the old (pre-iteration) session.
# Only the area OUTSIDE the reward frame is cropped. Cards stay at 1:1.
# The queue syntax and save guard are in hematite_cards.gd. Set prefix
# to the session name and cards to its list. Use bare except in vol3.
# old (generator at c4fbe185): 75:7:5,99:-8:4,37:4:4,102:4:8,50:0:-4,104:0:-72
# vol1: 23:-9:4,49:6:3,11:5:4,31:5:5,14:6:5,43:-12:27,102:4:8,5:4:7,7:-6:6,20:7:4,3:5:5,58:-5:5,9:7:5,24:-12:5,37:4:4,50:0:-4,104:0:-72
# vol2: 27:0:4,87:-6:4,29:3:7,4:7:5,155:-9:6,80:7:5,47:0:0,450:-10:4,62:-12:6,176:6:7,92:8:5,273:5:4,99:-8:4,550:-9:4,174:8:7,190:-4:6,75:7:5,75_77:7:5,75_60:7:5,75_30:7:5
# vol3: 54:7:5,73:-6:3
# studio.gd -- hematite 29,102 mac_@_%.png 1440 0 12 1 portrait
# studio.gd -- hematite 62 glass_@_%.png 1100 25 12 1 portrait
param([Parameter(Mandatory=$true)][string]$Source)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$Source = (Resolve-Path -LiteralPath $Source).Path

$margin = 42
$step = 384
$tile = 364
$high = 614
$stride = 696
$wide = 2*$margin + 5*$step + $tile
$fonts = @{}
$inks = @{}
$captured = [System.Collections.Generic.List[string]]::new()

function Get-PlateInk([string]$Color) {
    if (!$inks.ContainsKey($Color)) {
        $inks[$Color] = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#'+$Color))
    }
    return $inks[$Color]
}

function Write-PlateText($Text, $X, $Y, $Size, $Color, $Family='Segoe UI', $Style='Regular', $Align='Near') {
    $id = "$Family $Size $Style"
    if (!$fonts.ContainsKey($id)) {
        $fonts[$id] = [Drawing.Font]::new($Family, $Size, [Drawing.FontStyle]$Style, [Drawing.GraphicsUnit]::Pixel)
    }
    $fmt = [Drawing.StringFormat]::GenericTypographic
    $fmt.Alignment = [Drawing.StringAlignment]$Align
    $fmt.LineAlignment = [Drawing.StringAlignment]::Center
    $g.DrawString([string]$Text, $fonts[$id], (Get-PlateInk $Color), [Drawing.PointF]::new($X,$Y), $fmt)
    $fmt.Dispose()
}

function Draw-PlateHeader($Title, $Note, $Edition) {
    $g.Clear([Drawing.Color]::FromArgb(13,17,23))
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.SmoothingMode = 'AntiAlias'
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode = 'HighQuality'
    $g.FillRectangle((Get-PlateInk 'BE8060'),$margin,27,62,3)
    Write-PlateText 'A S T R A     /     Fe₂O₃' ($margin+82) 28 19 'D89A78' 'Segoe UI Semibold'
    Write-PlateText $Title ($margin-1) 90 65 'F7EFE3' 'Georgia'
    Write-PlateText $Edition ($wide-$margin) 53 21 'DAA383' 'Segoe UI Semibold' 'Regular' 'Far'
    Write-PlateText $Note ($wide-$margin) 103 29 'BECDDC' 'Segoe UI' 'Regular' 'Far'
    $g.FillRectangle((Get-PlateInk '41505E'),$margin,146,($wide-2*$margin),1)
}

function Write-PlateLabel($Column,$Row,$Span,$Label,$Seed) {
    $x = $margin + $step*$Column
    $y = 190 + $stride*$Row
    $length = $Span*$step-20
    Write-PlateText $Label ($x+3) $y 29 'F3E9DD' 'Georgia'
    Write-PlateText $Seed ($x+$length-3) $y 22 'D9A181' 'Segoe UI Semibold' 'Regular' 'Far'
    $g.FillRectangle((Get-PlateInk '30404E'),$x,($y+25),$length,1)
    $g.FillRectangle((Get-PlateInk 'AD7053'),$x,($y+24),48,3)
}

function Add-RewardCard($Column,$Row,$Name) {
    $img = [Drawing.Bitmap]::new((Join-Path $Source "$Name.png"))
    try {
        if ($img.Width -ne 390 -or $img.Height -ne 844) { throw "Wrong viewport for $Name" }
        # The card grows upwards and downwards with each line of badges.
        # Locate its brass rim and leave a slim margin outside that rim.
        $rim = @(123,138,154) | Where-Object { $img.GetPixel(195,$_).R -gt 75 } | Select-Object -First 1
        if (!$rim) { throw "Cannot find top frame for $Name" }
        $top = $rim-3
        $area = [Drawing.Rectangle]::new(17,$top,356,(844-2*$top))
        $part = $img.Clone($area,$img.PixelFormat)
        $g.DrawImageUnscaled($part, ($margin+$step*$Column+4), (227+$stride*$Row+$top-115))
        $part.Dispose()
        $captured.Add($Name)
    } finally { $img.Dispose() }
}

function Add-PlatePair($Row,$Column,$Title,$Left,$Right) {
    $a = $Left.Split('_')[1]
    $b = $Right.Split('_')[1]
    Write-PlateLabel $Column $Row 2 $Title "№ $a   /   $b"
    Add-RewardCard $Column $Row $Left
    Add-RewardCard ($Column+1) $Row $Right
}

function Add-PlateDetail($Row,$Title,$Seed,$Name,$Crop,$Top) {
    Write-PlateLabel 4 $Row 2 $Title "№ $Seed"
    $img = [Drawing.Bitmap]::new((Join-Path $Source "$Name.png"))
    try {
        $x = $margin+4*$step
        $w = $tile+$step
        $h = [int]($Crop*$high/$w)
        $dst = [Drawing.Rectangle]::new($x,(227+$stride*$Row),$w,$high)
        $src = [Drawing.Rectangle]::new([int](($img.Width-$Crop)/2),$Top,$Crop,$h)
        if ($src.Bottom -gt $img.Height) { throw "Outside macro $Name" }
        $g.DrawImage($img,$dst,$src,[Drawing.GraphicsUnit]::Pixel)
    } finally { $img.Dispose() }
}

function Save-PlateFile($Name,$Expected) {
    if ($captured.Count -ne $Expected) { throw "Wrong number of cards on $Name" }
    $g.Dispose()
    $path = Join-Path $PSScriptRoot "$Name.png"
    $page.Save($path,[Drawing.Imaging.ImageFormat]::Png)
    $page.Dispose()
    Write-Output "$Name  $($captured.Count) cards"
    $captured.Clear()
}

$page = [Drawing.Bitmap]::new($wide,(183+7*$stride),[Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [Drawing.Graphics]::FromImage($page)
Draw-PlateHeader 'Гематит' '38 игровых карточек и два крупных плана' 'КОЛЛЕКЦИЯ     /     II'

Add-PlatePair 0 0 'Specular iron' 'vol1_49' 'vol1_23'
Add-PlatePair 0 2 'Blade fan' 'vol1_11' 'vol1_31'
Add-PlatePair 0 4 'Kidney ore' 'vol1_14' 'vol1_43'
Add-PlatePair 1 0 'Iron rose' 'vol1_102' 'vol1_5'
Add-PlatePair 1 2 'Iron field' 'vol1_7' 'vol1_20'
Add-PlatePair 1 4 'Atypical habit' 'vol1_3' 'vol1_58'
Add-PlatePair 2 0 'Floater' 'vol1_9' 'vol1_24'
Add-PlatePair 2 2 'Rainbow film' 'vol1_37' 'vol1_50'
Add-PlatePair 2 4 'Druzy' 'vol2_27' 'vol2_87'
Add-PlatePair 3 0 'Blood mica' 'vol2_29' 'vol2_4'
Add-PlatePair 3 2 'Rising ore' 'vol2_155' 'vol2_80'
Add-PlatePair 3 4 'Blood pulse' 'vol2_47' 'vol2_450'
Add-PlatePair 4 0 'False mirror' 'vol2_62' 'vol2_176'
Add-PlatePair 4 2 'Living druse  ·  после касания' 'vol2_92' 'vol2_273'
Add-PlateDetail 4 'Отражение при повороте' 62 'glass_62_25' 904 179
Add-PlatePair 5 0 'Сочетания генов' 'vol2_99' 'vol2_550'
Add-PlatePair 5 2 'Сочетания генов' 'vol2_174' 'vol2_190'
Add-PlatePair 5 4 'На породе' 'vol3_54' 'vol3_73'

$finds = @('vol2_75','vol2_75_77','vol2_75_60','vol2_75_30')
$values = @(100,77,60,30)
for ($i=0; $i -lt 4; $i++) {
    Write-PlateLabel $i 6 1 '№ 75' "$($values[$i]) %"
    Add-RewardCard $i 6 $finds[$i]
}
Add-PlateDetail 6 'Кровавая слюда' 29 'mac_29_0' 1080 189
Save-PlateFile 'iter2_hematite' 38

$page = [Drawing.Bitmap]::new($wide,(183+2*$stride),[Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [Drawing.Graphics]::FromImage($page)
Draw-PlateHeader 'Гематит' 'Шесть находок в тех же ракурсах' 'СРАВНЕНИЕ     /     I — II'
$seeds = @(75,99,37,102,50,104)
$labels = @('Зеркала','Красные пластины','Радужная плёнка','Железная роза','Натёки','Вид снизу')
$after = @('vol2_75','vol2_99','vol1_37','vol1_102','vol1_50','vol1_104')
for ($i=0; $i -lt 6; $i++) {
    Write-PlateLabel $i 0 1 'До' "№ $($seeds[$i])"
    Add-RewardCard $i 0 "old_$($seeds[$i])"
    Write-PlateLabel $i 1 1 'После' $labels[$i]
    Add-RewardCard $i 1 $after[$i]
}
Save-PlateFile 'iter2_hematite_before' 12
foreach ($value in $fonts.Values) { $value.Dispose() }
foreach ($value in $inks.Values) { $value.Dispose() }
Copy-Item -LiteralPath (Join-Path $Source 'mac_102_0.png') -Destination (Join-Path $PSScriptRoot 'iter2_hematite_closeup.png')
