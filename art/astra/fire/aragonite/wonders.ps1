# Pack six untouched game cards above their three native studio views.
# Run after review.ps1 -Cards -Label wc2 and review.ps1 -Pixels 780 -Label wc_zoom.
param(
    [string]$CardDir = 'wc2',
    [string]$ZoomDir = 'wc_zoom'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$frames = @('331','561','18','465','88','354')
$details = @('331_-9_14_1.16_4','18_11_6_1.13_2','354_-9_10_1.16_4')
$dest = Join-Path (Resolve-Path "$PSScriptRoot/../..").Path 'wonders_aragonite.png'
$sheet = [Drawing.Bitmap]::new(2340,1624)
$canvas = [Drawing.Graphics]::FromImage($sheet)
$checks = @()
try {
    $canvas.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
    for ($i=0; $i -lt 9; $i++) {
        if ($i -lt 6) {
            $name = $frames[$i]
            $folder = $CardDir
            $rect = [Drawing.Rectangle]::new(($i*390),0,390,844)
        } else {
            $name = $details[$i-6]
            $folder = $ZoomDir
            $rect = [Drawing.Rectangle]::new((($i-6)*780),844,780,780)
        }
        $file = Join-Path $PSScriptRoot "work/$folder/$name.png"
        $src = [Drawing.Bitmap]::new($file)
        try {
            if ($src.Size -ne $rect.Size) { throw "Unexpected size $file" }
            $canvas.DrawImageUnscaled($src,$rect.Location)
            $checks += [PSCustomObject]@{ File = $file; Rect = $rect }
        } finally { $src.Dispose() }
    }
    $sheet.Save($dest,[Drawing.Imaging.ImageFormat]::Png)
} finally { $canvas.Dispose(); $sheet.Dispose() }

function Read-AragonitePixels([Drawing.Bitmap]$Bitmap) {
    $area = [Drawing.Rectangle]::new(0,0,$Bitmap.Width,$Bitmap.Height)
    $pixels = $Bitmap.LockBits($area,[Drawing.Imaging.ImageLockMode]::ReadOnly,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        $raw = [byte[]]::new($pixels.Stride*$pixels.Height)
        [Runtime.InteropServices.Marshal]::Copy($pixels.Scan0,$raw,0,$raw.Length)
        return [Convert]::ToBase64String($raw)
    } finally { $Bitmap.UnlockBits($pixels) }
}
$read = [Drawing.Bitmap]::new($dest)
try {
    foreach ($test in $checks) {
        $piece = $read.Clone($test.Rect,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $src = [Drawing.Bitmap]::new($test.File)
        try {
            if ((Read-AragonitePixels $piece) -cne (Read-AragonitePixels $src)) { throw "Pixel mismatch $($test.File)" }
        } finally { $src.Dispose(); $piece.Dispose() }
    }
    Write-Output "$($checks.Count) matching frames, $($read.Width) x $($read.Height) at $dest"
} finally { $read.Dispose() }
