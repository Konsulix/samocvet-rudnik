# Arrange the game captures and the Godot studio exposures from the report.
# Only the 2x macro views are reduced. The cards are copied at native size.
param(
    [Parameter(Mandatory=$true)][string]$Source,
    [string]$Output
)
$ErrorActionPreference = 'Stop'
if (-not $Output) { $Output = Join-Path $PSScriptRoot 'wonders_hematite.png' }
Add-Type -AssemblyName System.Drawing
$groups = @(
    @{ Title='Blood pulse'; Pair=@(450,47); Yaw=-15 }
    @{ Title='Iron field'; Pair=@(20,602); Yaw=7 }
    @{ Title='False mirror'; Pair=@(62,176); Yaw=-15 }
)
$sheet = [Drawing.Bitmap]::new(2436,1788,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [Drawing.Graphics]::FromImage($sheet)
$heading = [Drawing.Font]::new('Georgia',38,'Bold','Pixel')
$caption = [Drawing.Font]::new('Segoe UI Semibold',21,'Regular','Pixel')
$ivory = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(245,233,212))
$brass = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(213,179,131))
$rule = [Drawing.Pen]::new([Drawing.Color]::FromArgb(85,71,55))
$center = [Drawing.StringFormat]::new()
$center.Alignment = 'Center'
$center.LineAlignment = 'Center'
function Copy-HematiteFrame([string]$Name,[int]$X,[int]$Y,[bool]$Macro) {
    $pic = [Drawing.Bitmap]::FromFile((Join-Path $Source $Name))
    try {
        if ($Macro) {
            if ($pic.Width -ne 1560 -or $pic.Height -ne 1560) { throw "Unexpected macro size in $Name" }
            $g.DrawImage($pic,[Drawing.Rectangle]::new($X,$Y,780,780))
        } else {
            if ($pic.Width -ne 390 -or $pic.Height -ne 844) { throw "Unexpected card size in $Name" }
            $g.DrawImageUnscaled($pic,$X,$Y)
        }
    } finally { $pic.Dispose() }
}
try {
    $g.Clear([Drawing.Color]::FromArgb(10,12,18))
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode = 'Half'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    for ($i=0; $i -lt $groups.Count; $i++) {
        $item = $groups[$i]
        $x = 24+804*$i
        $first = $item.Pair[0]
        $g.DrawString($item.Title,$heading,$ivory,[single]$x,[single]19)
        $detail = "Detail   /   $first"
        $w = $g.MeasureString($detail,$caption).Width
        $g.DrawString($detail,$caption,$brass,[single]($x+778-$w),[single]34)
        Copy-HematiteFrame "detail_${first}_$($item.Yaw).png" $x 84 $true
        for ($c=0; $c -lt 2; $c++) {
            $id = $item.Pair[$c]
            $cx = $x+390*$c
            $g.DrawLine($rule,($cx+18),892,($cx+118),892)
            $g.DrawLine($rule,($cx+272),892,($cx+372),892)
            $g.DrawString("Seed $id",$caption,$brass,[Drawing.RectangleF]::new($cx,864,390,56),$center)
            Copy-HematiteFrame "card_$id.png" $cx 920 $false
        }
    }
    $sheet.Save($Output,[Drawing.Imaging.ImageFormat]::Png)
} finally {
    foreach ($object in @($g,$sheet,$ivory,$brass,$rule,$heading,$caption,$center)) { $object.Dispose() }
}
