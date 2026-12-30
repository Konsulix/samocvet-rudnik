# Compose from unscaled 390 x 844 captures by fulgurite_cards.gd.
# Inputs: card_<seed>[_<condition>|_life].png and the 794 px views from fulgurite_details.gd.
param([Parameter(Mandatory=$true)][string]$Folder)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$Folder = (Resolve-Path -LiteralPath $Folder).Path
$Out = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$Pad = 48
$Step = 404
$Width = $Pad * 2 + 6 * $Step - 14
$Height = 844
$Row = 968
$Header = 148
$Old = @('42','51','6','10','72','37')
$Series = @(
    'Обычные находки|45~Грозовой корень|70~Парные жерла|39~Продольный скол|14~Возврат|59~Грозовой корень|21~Парные жерла',
    'Цвет стекла|22~Мёд|62~Мёд|11~Иней|13~Иней|72~Сумерки|121~Сумерки',
    'Редкие формы|24~Шрам удара|10~Шрам удара|91~Раскат|877~Раскат|137~Шаровая молния|38~Шаровая молния',
    'Слои, плёнка и щётка|69~Зональность|42~Зональность|12~Радужная плёнка|1471~Радужная плёнка|17~Друза|32~Друза',
    'Веер, осколки и воздух|49~Нетипичная форма|148~Нетипичная форма|29~Застывший разлёт|2~Застывший разлёт|326~Пузырьки|178~Пузырьки',
    'Собственные гены фульгурита|126~Негатив|522~Негатив|118~Остаточный разряд|37~Остаточный разряд|macro37~Электрум переходит из одного обломка в другой.',
    'Сочетания генов и жизнь на породе|479~Четыре гена|1022~Пять генов|800~Четыре гена|590~Три гена|184_life~Папоротники и мох|458_life~Лилии и грибы',
    'Состояние одной находки|6~Целая  ·  100|6_80~Лёгкий износ  ·  80|6_60~Скол  ·  60|6_30~Разлом  ·  30|macro6~Скол у края жерла при сохранности 60.'
)
function New-Ink([string]$hex) {
    return [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml($hex))
}
$Ivory = New-Ink '#F2EADC'
$Copper = New-Ink '#E0AE71'
$Muted = New-Ink '#ABBDB9'
$Bar = New-Ink '#304041'
$Serif = [System.Drawing.Font]::new('Georgia',58,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$Topic = [System.Drawing.Font]::new('Segoe UI Semibold',32,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$Small = [System.Drawing.Font]::new('Segoe UI',23,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
$Mono = [System.Drawing.Font]::new('Consolas',23,[System.Drawing.FontStyle]::Regular,[System.Drawing.GraphicsUnit]::Pixel)
function Write-LineText($canvas,$font,$pen,$x,$y,[string]$words) {
    $canvas.DrawString($words,$font,$pen,[single]$x,[single]$y)
}
function Write-Plate([bool]$compare) {
    $n = if ($compare) { 2 } else { $Series.Count }
    $name = if ($compare) { 'iter2_fulgurite_before.png' } else { 'iter2_fulgurite.png' }
    $summary = if ($compare) { 'Шесть прежних сидов' } else { '44 карточки   •   14 генов и форм' }
    $title = if ($compare) { 'Фульгурит. До и после' } else { 'Фульгурит. Вторая итерация' }
    $bitmap = [System.Drawing.Bitmap]::new($Width,($Header+$Row*$n+28),[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $canvas = [System.Drawing.Graphics]::FromImage($bitmap)
    $canvas.Clear([System.Drawing.ColorTranslator]::FromHtml('#101819'))
    $canvas.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $canvas.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    Write-LineText $canvas $Serif $Ivory ($Pad-3) 34 $title
    $span = $canvas.MeasureString($summary,$Topic).Width
    Write-LineText $canvas $Topic $Muted ($Width-$Pad-$span) 58 $summary
    $canvas.FillRectangle($Copper,$Pad,129,($Width-2*$Pad),2)
    if ($compare) { $prior = [System.Drawing.Bitmap]::new((Join-Path $Out 'final_fulgurite.png')) }
    $checks = [System.Collections.Generic.List[string]]::new()
    for ($i=0; $i -lt $n; $i++) {
        $top = $Header+$i*$Row
        if ($compare) {
            $heading = if ($i -eq 0) { 'До' } else { 'После' }
            $entries = $Old
        } else {
            $parts = $Series[$i].Split('|')
            $heading = $parts[0]
            $entries = $parts[1..($parts.Length-1)]
        }
        Write-LineText $canvas $Mono $Copper $Pad ($top+14) ('{0:00}' -f ($i+1))
        Write-LineText $canvas $Topic $Ivory ($Pad+50) ($top+2) $heading
        $pos = 0
        foreach ($entry in $entries) {
            $spec = $entry.Split('~')
            $key = $spec[0]
            $macro = $key.StartsWith('macro')
            $x = $Pad+$pos*$Step
            $y = $top+96
            $file = switch ($key) {
                'macro37' { 'detail_37_100_0.png' }
                'macro6' { 'detail_6_60_-15.png' }
                default { 'card_'+$key+'.png' }
            }
            $pixels = if ($macro) { 794 } else { 390 }
            $high = if ($macro) { 794 } else { 844 }
            $seed = ($key -replace '^macro','').Split('_')[0]
            $prefix = if ($macro) { 'Крупный план' } elseif ($spec.Length -gt 1) { $spec[1] } else { '' }
            Write-LineText $canvas $Small $Muted $x ($top+52) $prefix
            $seedText = '№ '+$seed
            $sx = $x+$pixels-$canvas.MeasureString($seedText,$Mono).Width
            Write-LineText $canvas $Mono $Copper $sx ($top+56) $seedText
            if ($compare -and $i -eq 0) {
                $region = [System.Drawing.Rectangle]::new(($pos*390),0,390,844)
                $image = $prior.Clone($region,$prior.PixelFormat)
                $file = 'original'
            } else {
                $image = [System.Drawing.Bitmap]::new((Join-Path $Folder $file))
            }
            if ($image.Width -ne $pixels -or $image.Height -ne $high) { throw "Wrong capture size for $file" }
            $canvas.DrawImageUnscaled($image,$x,$y)
            $image.Dispose()
            $checks.Add("$file,$pos,$x,$y,$pixels,$high")
            if ($macro) {
                Write-LineText $canvas $Small $Muted $x ($y+804) $spec[1]
                $pos += 2
            } else { $pos++ }
        }
        if ($pos -ne 6) { throw "Incomplete row $i" }
        if ($i+1 -lt $n) { $canvas.FillRectangle($Bar,$Pad,($top+954),($Width-2*$Pad),1) }
    }
    if ($compare) { $prior.Dispose() }
    $canvas.Dispose()
    $bitmap.Save((Join-Path $Out $name),[System.Drawing.Imaging.ImageFormat]::Png)
    Write-Output "$name $($bitmap.Width) x $($bitmap.Height)"
    $bitmap.Dispose()
    [System.IO.File]::WriteAllLines((Join-Path $Folder ($name+'.csv')),$checks)
}
Write-Plate $true
Write-Plate $false
foreach ($resource in @($Serif,$Topic,$Small,$Mono,$Ivory,$Muted,$Copper,$Bar)) { $resource.Dispose() }
