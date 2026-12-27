# Build the two native-size sheets. Use -Capture once for the real cards.
# Re-running without it reassembles the saved frames, with pixel checks.
param([switch]$Capture, [switch]$Proof)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$work = Join-Path $PSScriptRoot 'work/iter2'
$art = (Resolve-Path "$PSScriptRoot/../..").Path
$first = '5,84,24,137,1,2,40,38,35,72,69,44,31,111,81,80,20,56,45,121,58,15,7,212'
$second = '8,9,87,105,85,596,331,820,18,241,88,265,33,320,93,210,life24,life1,106,973,307,932,30,30@80,30@60,30@35'
$close = '44:-12:11:1.31,93:5:4:1.56'
if ($Capture) {
    & "$PSScriptRoot/review.ps1" -Cards -Label iter2/nativeA -Columns 6 -Seeds $first
    & "$PSScriptRoot/review.ps1" -Cards -Label iter2/nativeB -Columns 5 -Seeds $second
    & "$PSScriptRoot/review.ps1" -Label iter2/detail2 -Pixels 796 -Columns 2 -Seeds $close
}

# One line per row, labels kept outside every captured pixel.
$rows = @(
    'Starburst|5,84|Cyclic twins|24,137|Silk fan|1,2',
    'Iron flower|40,38|Atypical habit|35,72|Floater|69,44',
    'Sea silk|31,111|Lilac smoke|81,80|Wild peach|20,56',
    'Honeycomb|45,121|Zoned|58,15|Phantom|7,212',
    'Rainbow film|8,9|Druzy|87,105|Living druse|85,596',
    'Bottomless|331,820|Stone breath|18,241|Pearl molt|88,265',
    'Sun cradle|33,320|Hidden horizon|93,210|Plants and butterflies|life24,life1',
    'Four genes|106,973|Four genes|307,932|Glass    /    detail|44:-12:11:1.31',
    'Whole    /    Slight wear|30,30@80|Chipped    /    Broken|30@60,30@35|Horizon    /    detail|93:5:4:1.56'
)
$archive = '58,35,40,93,45,33'.Split(',')
$files = @{}
foreach ($key in $first.Split(',')) { $files[$key] = Join-Path $work "nativeA/$key.png" }
foreach ($key in $second.Split(',')) { $files[$key] = Join-Path $work "nativeB/$key.png" }
foreach ($key in $close.Split(',')) { $files[$key] = Join-Path $work ('detail2/'+$key.Replace(':','_')+'.png') }
$old = Join-Path $art 'final_aragonite.png'

function Get-FrameHash([Drawing.Bitmap]$Bitmap) {
    $rect = [Drawing.Rectangle]::new(0,0,$Bitmap.Width,$Bitmap.Height)
    $pixels = $Bitmap.LockBits($rect,[Drawing.Imaging.ImageLockMode]::ReadOnly,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $raw = [byte[]]::new($pixels.Stride*$pixels.Height)
        [Runtime.InteropServices.Marshal]::Copy($pixels.Scan0,$raw,0,$raw.Length)
        return [Convert]::ToBase64String($sha.ComputeHash($raw))
    } finally { $Bitmap.UnlockBits($pixels); $sha.Dispose() }
}
function Add-AragoniteFrame([string]$Source,[int]$X,[int]$Y,[int]$Part=-1) {
    $pic = [Drawing.Bitmap]::new($Source)
    try {
        if ($Part -ge 0) {
            if ($pic.Width -ne 2340 -or $pic.Height -ne 844) { throw 'Archive dimensions' }
            $crop = [Drawing.Rectangle]::new(($Part*390),0,390,844)
            $panel = $pic.Clone($crop,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
        } else { $panel = $pic }
        try {
            $detail = $Source -like '*\detail2\*'
            $w = if ($detail) {796} else {390}
            $h = if ($detail) {796} else {844}
            if ($panel.Width -ne $w -or $panel.Height -ne $h) { throw "Frame dimensions $Source" }
            $canvas.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
            $canvas.DrawImageUnscaled($panel,$X,$Y)
            $canvas.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceOver
            $area = [Drawing.Rectangle]::new($X,$Y,$w,$h)
            $checks.Add(@{Rect=$area; Expected=(Get-FrameHash $panel); Name=$Source})
        } finally { if ($Part -ge 0) { $panel.Dispose() } }
    } finally { $pic.Dispose() }
}
function Write-SheetLabel([string]$Caption,[int]$X,[int]$Y,[int]$Length,[Drawing.Font]$Typeface,[Drawing.Brush]$Ink,[switch]$End) {
    $box = [Drawing.RectangleF]::new($X,$Y,$Length,($Typeface.Height+9))
    $layout = [Drawing.StringFormat]::new()
    try {
        if ($End) { $layout.Alignment = [Drawing.StringAlignment]::Far }
        if ($canvas.MeasureString($Caption,$Typeface).Width -gt $Length) { throw "Caption overflow $Caption" }
        $canvas.DrawString($Caption,$Typeface,$Ink,$box,$layout)
    } finally { $layout.Dispose() }
}
function New-AragoniteSheet([bool]$Comparison) {
    $count = if ($Comparison) {2} else {$rows.Count}
    $name = if ($Comparison) {'iter2_aragonite_before'} else {'iter2_aragonite'}
    $path = Join-Path $art "$name.png"
    $left = 42
    $width = 2504
    $line = 927
    $header = 146
    $sheet = [Drawing.Bitmap]::new($width,($header+$count*$line+16))
    $canvas = [Drawing.Graphics]::FromImage($sheet)
    $checks = [Collections.Generic.List[object]]::new()
    try {
        $canvas.Clear([Drawing.ColorTranslator]::FromHtml('#101820'))
        $canvas.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $subtitle = if ($Comparison) {'SIX ORIGINAL SEEDS     /     BEFORE AND AFTER'} else {'SECOND ITERATION     /     50 GAME CARDS     /     2 DETAILS'}
        Write-SheetLabel 'Aragonite' $left 28 620 $title $cream
        Write-SheetLabel $subtitle $left 71 2420 $small $sand -End
        $canvas.DrawLine($rule,$left,125,($width-$left),125)
        for ($r=0; $r -lt $count; $r++) {
            $top = $header+$r*$line
            $y = $top+54
            if ($Comparison) {
                for ($i=0; $i -lt 6; $i++) {
                    $x = $left+$i*406
                    $key = $archive[$i]
                    $caption = if ($r -eq 0) {'Before'} else {'After'}
                    Write-SheetLabel $caption $x $top 200 $head $cream
                    Write-SheetLabel "SEED  $key" $x ($top+5) 390 $small $sand -End
                    if ($r -eq 0) { Add-AragoniteFrame $old $x $y $i }
                    else { Add-AragoniteFrame $files[$key] $x $y }
                }
                continue
            }
            $fields = $rows[$r].Split('|')
            for ($i=0; $i -lt 3; $i++) {
                $x = $left+$i*812
                $keys = $fields[2*$i+1].Split(',')
                $numbers = ($keys | ForEach-Object { ($_ -replace '^life','').Split(':')[0] }) -join '    /    '
                if ($r -eq 8 -and $i -lt 2) {
                    $numbers = if ($i -eq 0) {'30    /    100, 80'} else {'30    /    60, 35'}
                }
                Write-SheetLabel $fields[2*$i] $x $top 510 $head $cream
                Write-SheetLabel $numbers ($x+510) ($top+5) 286 $small $sand -End
                if ($keys.Count -eq 1) { Add-AragoniteFrame $files[$keys[0]] $x ($y+24) }
                else {
                    Add-AragoniteFrame $files[$keys[0]] $x $y
                    Add-AragoniteFrame $files[$keys[1]] ($x+406) $y
                }
            }
        }
        $expected = if ($Comparison) {12} else {52}
        if ($checks.Count -ne $expected) { throw 'Frame count' }
        $sheet.Save($path,[Drawing.Imaging.ImageFormat]::Png)
    } finally { $canvas.Dispose(); $sheet.Dispose() }
    $saved = [Drawing.Bitmap]::new($path)
    try {
        foreach ($check in $checks) {
            $sample = $saved.Clone($check.Rect,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
            try {
                if ((Get-FrameHash $sample) -cne $check.Expected) { throw "Pixel mismatch $($check.Name)" }
            } finally { $sample.Dispose() }
        }
        Write-Output "$name   $($saved.Width) x $($saved.Height)   $($checks.Count) matching frames"
        if ($Proof) {
            $factor = if ($Comparison) {0.72} else {0.28}
            $preview = [Drawing.Bitmap]::new($saved,[int]($saved.Width*$factor),[int]($saved.Height*$factor))
            try { $preview.Save("$work/$name.png",[Drawing.Imaging.ImageFormat]::Png) }
            finally { $preview.Dispose() }
        }
    } finally { $saved.Dispose() }
}
$title = [Drawing.Font]::new('Georgia',68,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
$head = [Drawing.Font]::new('Segoe UI Semibold',28,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
$small = [Drawing.Font]::new('Consolas',23,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
$cream = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#F4F1E6'))
$sand = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#EAC590'))
$rule = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#54636A'),2)
try {
    New-AragoniteSheet $true
    New-AragoniteSheet $false
} finally {
    foreach ($item in @($title,$head,$small,$cream,$sand,$rule)) { $item.Dispose() }
}
