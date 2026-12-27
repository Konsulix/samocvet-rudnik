# Assemble native 390x844 game captures. Captions are always outside the card.
# Run after realgar_cards.gd. The four folders contain unchanged PNGs.
param([string]$Source = (Join-Path $PSScriptRoot 'realgar\iter2'),
      [string]$Target = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$cards = @(
    '171|Throne / Carmine', '30|Scissor twin / Poppy red', '1|Comb / Persimmon',
    '42|Rosette / Poppy red', '135|Throne / Persimmon', '195|Comb / Poppy red',
    '500|Cinder wreath', '69|Cinder wreath', '240|First bond',
    '851|First bond', '298|Stillfall', '717|Stillfall',
    '22|One blood', '130|One blood', '25|Sun dust',
    '50|Sun dust', '8|Phantom', '85|Phantom',
    '28|Rainbow film', '124|Rainbow film', '48|Zoned',
    '134|Zoned', '189|Druzy', '374|Druzy',
    '9|Floater', '13|Floater', '11|Atypical habit',
    '276|Atypical habit', '21|Calcite', '31|Calcite',
    '1418|Living druse', '1740|Living druse', '37|Four genes',
    '530|Four genes', '815|Four genes', '1116|Four genes',
    '85_100|Integrity 100', '85_80|Integrity 80', '85_60|Integrity 60',
    '85_30|Integrity 30', 'life208|Life on the matrix', 'life279|Life on the matrix'
)
$paired = @('85','19','25','12','89','33')
$rows = @(
    'Ordinary finds',
    'Signature forms and Stillfall',
    'Inside the crystal',
    'Film, colour zones and overgrowth',
    'Free growth, habits and companions',
    'Living druse and mixed finds',
    'Condition and life on the rock'
)
$old = @('Fire phantom','Scissor twin','Sun dust','Rosette','Eclipse','Stopped time')
$new = @('Phantom','Phantom / Rainbow film','Sun dust','Rainbow film','Cinder wreath / Zoned','Stillfall / Calcite')

function New-SheetFont([string]$Family, [int]$Size) {
    return [Drawing.Font]::new($Family,$Size,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
}
function New-SheetBrush([string]$Hex) {
    return [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($Hex))
}
$title = New-SheetFont 'Georgia' 57
$section = New-SheetFont 'Segoe UI Semibold' 29
$caption = New-SheetFont 'Segoe UI Semibold' 21
$number = New-SheetFont 'Consolas' 21
$ink = New-SheetBrush '#FAEDDA'
$light = New-SheetBrush '#DDBF98'
$dim = New-SheetBrush '#C3B4AC'
$accent = New-SheetBrush '#F37E55'
$rule = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#704132'),1)
$back = [Drawing.ColorTranslator]::FromHtml('#130F11')
$width = 6*390+5*16+2*44
$step = 963

function Write-RealgarSheet([bool]$Pair) {
    $count = if ($Pair) {2} else {7}
    $name = if ($Pair) {'iter2_realgar_before.png'} else {'iter2_realgar.png'}
    $file = Join-Path $Target $name
    $height = 110+$count*$step+22
    $sheet = [Drawing.Bitmap]::new($width,$height,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $canvas = [Drawing.Graphics]::FromImage($sheet)
    $canvas.Clear($back)
    $canvas.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $canvas.DrawString('Realgar',$title,$ink,40,18)
    $head = if ($Pair) {'BEFORE  /  AFTER     +     6 MATCHED SEEDS'} else {'42 GAME CARDS     /     13 GENES AND FORMS'}
    $canvas.DrawString($head,$number,$light,($width-51-$canvas.MeasureString($head,$number).Width),47)
    $sources = [Collections.Generic.List[string]]::new()
    for ($r=0; $r -lt $count; $r++) {
        $top = 110+$r*$step
        $label = if ($Pair) { @('Before','After')[$r] } else { $rows[$r] }
        $canvas.DrawLine($rule,44,$top,($width-44),$top)
        $canvas.DrawString(('{0:D2}' -f ($r+1)),$number,$accent,43,($top+23))
        $canvas.DrawString($label,$section,$ink,93,($top+13))
        for ($c=0; $c -lt 6; $c++) {
            $left = 44+$c*406
            if ($Pair) {
                $key = $paired[$c]
                $desc = if ($r -eq 0) { $old[$c] } else { $new[$c] }
                $dir = if ($r -eq 0) {'before'} else {'after'}
            } else {
                $key,$desc = $cards[$r*6+$c].Split('|')
                $dir = if ($key.Contains('_')) {'wear'} elseif ($key -in $paired -or $key -eq '9') {'after'} else {'cards'}
            }
            $seed = '#' + (($key -split '_')[0] -replace '^life','')
            $canvas.DrawString($desc,$caption,$light,($left-1),($top+56))
            $canvas.DrawString($seed,$number,$dim,($left+390-$canvas.MeasureString($seed,$number).Width),($top+59))
            $path = Join-Path $Source "$dir\$key.png"
            $sources.Add($path)
            $image = [Drawing.Bitmap]::new($path)
            try {
                if ($image.Width -ne 390 -or $image.Height -ne 844) { throw "Bad size $path" }
                $canvas.DrawImageUnscaled($image,$left,($top+91))
            } finally { $image.Dispose() }
        }
    }
    $canvas.Dispose()
    # Read the saved file back. Check RGB on a regular grid against every capture.
    $sheet.Save($file,[Drawing.Imaging.ImageFormat]::Png)
    $sheet.Dispose()
    $saved = [Drawing.Bitmap]::new($file)
    for ($i=0; $i -lt $sources.Count; $i++) {
        $image = [Drawing.Bitmap]::new($sources[$i])
        $left = 44+($i%6)*406
        $top = 201+[int][Math]::Floor($i/6)*$step
        for ($y=0; $y -lt 844; $y+=17) {
            for ($x=0; $x -lt 390; $x+=17) {
                if ($saved.GetPixel(($left+$x),($top+$y)).ToArgb() -ne $image.GetPixel($x,$y).ToArgb()) {
                    throw "Mismatched pixels in $($sources[$i])"
                }
            }
        }
        $image.Dispose()
    }
    Write-Output "$name $($saved.Width) x $($saved.Height), $($sources.Count) checked cards"
    $saved.Dispose()
}
Write-RealgarSheet $true
Write-RealgarSheet $false
foreach ($tool in @($ink,$light,$dim,$accent,$rule,$title,$section,$caption,$number)) { $tool.Dispose() }
