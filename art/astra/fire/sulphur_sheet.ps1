param([string]$Source = (Join-Path $PSScriptRoot 'sulphur_tmp/iter2'))
# Assemble full-size game captures. No scaling, colour changes or annotations inside a card.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$Source = (Resolve-Path -LiteralPath $Source).Path
$out = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$gold = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#f4d18c'))
$chalk = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#f5eee0'))
$smoke = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#a0b0b6'))
$line = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#5a513f'),2)
$head = [Drawing.Font]::new('Georgia',56,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
$sub = [Drawing.Font]::new('Segoe UI Semibold',30,[Drawing.GraphicsUnit]::Pixel)
$index = [Drawing.Font]::new('Segoe UI Semibold',22,[Drawing.GraphicsUnit]::Pixel)
$small = [Drawing.Font]::new('Segoe UI',22,[Drawing.GraphicsUnit]::Pixel)
$gap = 18
$step = 390+$gap
$rowH = 976
$margin = 48
$top = 150
$places = [Collections.ArrayList]::new()
function New-SulphurPage([int]$cols,[int]$rows,[string]$title,[string]$info) {
    $script:page = [Drawing.Bitmap]::new(($cols*$step-$gap+2*$margin),($top+$rows*$rowH+8),[Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $script:g = [Drawing.Graphics]::FromImage($page)
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.Clear([Drawing.ColorTranslator]::FromHtml('#10171b'))
    $g.DrawString($title,$head,$chalk,43,33)
    $w = $g.MeasureString($info,$sub).Width
    $g.DrawString($info,$sub,$gold,($page.Width-$w-45),59)
    $places.Clear()
}
function Add-SulphurSection([int]$r,[int]$c,[int]$n,[string]$label) {
    $x = $margin+$c*$step
    $y = $top+$r*$rowH
    $g.DrawLine($line,$x,$y,($x+$n*$step-$gap),$y)
    $g.DrawString($label,$sub,$gold,($x-2),($y+7))
}
function Add-SulphurCard([int]$r,[int]$c,[string]$path,[string]$caption='') {
    $item = $path.Split('/')
    $file = Join-Path $Source ($item[0]+'/card'+$item[1]+'.png')
    $number = '№ '+$item[1].Split('_')[0]
    $x = $margin+$c*$step
    $y = $top+$r*$rowH+91
    $g.DrawString($number,$index,$chalk,($x-2),($y-36))
    if ($caption) {
        $w = $g.MeasureString($caption,$small).Width
        $g.DrawString($caption,$small,$smoke,($x+390-$w),($y-36))
    }
    $src = [Drawing.Bitmap]::new($file)
    if ($src.Width -ne 390 -or $src.Height -ne 844) { throw "Wrong card size $file" }
    $g.DrawImageUnscaled($src,$x,$y)
    $src.Dispose()
    [void]$places.Add(@($file,$x,$y))
}
function Add-SulphurPair([int]$r,[int]$c,[string]$title,[string]$first,[string]$second) {
    Add-SulphurSection $r $c 2 $title
    Add-SulphurCard $r $c $first
    Add-SulphurCard $r ($c+1) $second
}
function Save-SulphurPage([string]$filename,[int]$expected) {
    if ($places.Count -ne $expected) { throw 'Wrong card count' }
    $file = Join-Path $out $filename
    $g.Dispose()
    $page.Save($file,[Drawing.Imaging.ImageFormat]::Png)
    Write-Output "$filename $($page.Width) x $($page.Height), $expected cards"
    $page.Dispose()
    $map = Join-Path $Source ($filename+'.tsv')
    $places | ForEach-Object { "$($_[0])`t$($_[1])`t$($_[2])" } | Set-Content -LiteralPath $map -Encoding UTF8
}
New-SulphurPage 6 2 'Самородная сера' 'Одинаковые семена  /  до и после'
$old = @(7,14,59,25,41,95)
$labels = @('Monarch','Sawtooth','Split peak','Upfall','Suncoil','Ductile')
$updated = @('Phantom','Zoned','Hopper, Phantom','Stillfall','Suncoil','Ductile')
Add-SulphurSection 0 0 6 'До изменений'
Add-SulphurSection 1 0 6 'Вторая итерация'
for ($i=0; $i -lt 6; $i++) {
    Add-SulphurCard 0 $i ('before/'+$old[$i]) $labels[$i]
    Add-SulphurCard 1 $i ('after/'+$old[$i]) $updated[$i]
}
Save-SulphurPage 'iter2_sulphur_before.png' 12

New-SulphurPage 11 4 'Самородная сера' 'Вторая итерация  /  14 признаков  /  44 карточки'
Add-SulphurSection 0 0 3 'Обычные находки'
Add-SulphurCard 0 0 'plain/9' 'Split peak'
Add-SulphurCard 0 1 'plain/29' 'Monarch'
Add-SulphurCard 0 2 'plain/1' 'Sawtooth'
Add-SulphurPair 0 3 'Phantom' 'after/7' 'inner/72'
Add-SulphurPair 0 5 'Zoned' 'after/14' 'inner/3'
Add-SulphurPair 0 7 'Iris veil' 'inner/83' 'inner/99'
Add-SulphurPair 0 9 'Rainbow film' 'inner/4' 'film/417'
Add-SulphurSection 1 0 3 'Обычные находки'
Add-SulphurCard 1 0 'plain/8' 'Fumarole'
Add-SulphurCard 1 1 'plain/42' 'Monarch'
Add-SulphurCard 1 2 'plain/51' 'Monarch'
Add-SulphurPair 1 3 'Hopper' 'inner/31' 'inner/62'
Add-SulphurPair 1 5 'Atypical habit' 'inner/111' 'inner/118'
Add-SulphurPair 1 7 'Floater' 'inner/63' 'inner/69'
Add-SulphurPair 1 9 'Druzy' 'forms2/90' 'forms2/32'
Add-SulphurSection 2 0 2 'Сохранность'
Add-SulphurCard 2 0 'mixed/59' '100  /  Целый'
Add-SulphurCard 2 1 'mixed/59_80' '80  /  Лёгкий износ'
Add-SulphurSection 2 2 1 'Жизнь на породе'
Add-SulphurCard 2 2 'life1/9'
Add-SulphurPair 2 3 'Living druse' 'plain/49' 'plain/323'
Add-SulphurPair 2 5 'Catena' 'forms2/23' 'forms2/129'
Add-SulphurPair 2 7 'Suncoil' 'after/41' 'forms2/30'
Add-SulphurPair 2 9 'Сочетания' 'mixed/57' 'mixed/123'
Add-SulphurSection 3 0 2 'Сохранность'
Add-SulphurCard 3 0 'mixed/59_60' '60  /  Сколы'
Add-SulphurCard 3 1 'mixed/59_30' '30  /  Сломан'
Add-SulphurSection 3 2 1 'Жизнь на породе'
Add-SulphurCard 3 2 'life1/29'
Add-SulphurPair 3 3 'Stillfall' 'forms2/36' 'forms2/43'
Add-SulphurPair 3 5 'Poise' 'forms2/48' 'forms2/178'
Add-SulphurPair 3 7 'Ductile' 'after/95' 'forms2/87'
Add-SulphurPair 3 9 'Сочетания' 'mixed/436' 'mixed/1349'
Save-SulphurPage 'iter2_sulphur.png' 44
foreach ($resource in @($gold,$chalk,$smoke,$line,$head,$sub,$index,$small)) { $resource.Dispose() }
