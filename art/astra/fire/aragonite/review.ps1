# Local previews and native-size contact sheets. The specimen stays in the game renderer.
param(
    [string]$Seeds = '1,2,3,4,5,6',
    [int]$Pixels = 384,
    [int]$Columns = 3,
    [string]$Label = 'views',
    [switch]$Cards,
    [switch]$Assemble
)
$ErrorActionPreference = 'Stop'
$G = Join-Path $env:USERPROFILE 'Desktop/godot/Godot_v4.7.2-stable_win64_console.exe'
$project = Join-Path $PSScriptRoot '../../../../godot'
$dest = Join-Path $PSScriptRoot "work/$Label"
[void][System.IO.Directory]::CreateDirectory($dest)
$keys = $Seeds.Split(',')
if (!$Assemble) {
    if ($Cards) {
        $driver = Join-Path $PSScriptRoot 'cards.gd'
        & $G --path $project --resolution 390x844 --max-fps 60 -s $driver -- save=aragonite_gallery quiet area=0 reveal=1 astra=aragonite "dest=$dest" "list=$Seeds"
    } else {
        $driver = Join-Path $PSScriptRoot 'view.gd'
        & $G --path $project --resolution 192x192 --max-fps 60 -s $driver -- $dest $Pixels $Seeds
    }
    if ($LASTEXITCODE -ne 0) { throw 'Godot preview failed' }
}
Add-Type -AssemblyName System.Drawing
$w = if ($Cards) {390} else {$Pixels}
$h = if ($Cards) {844} else {$Pixels}
$cols = [Math]::Min($Columns,$keys.Length)
$rows = [int][Math]::Ceiling($keys.Length / $cols)
$sheet = [Drawing.Bitmap]::new($cols*$w,$rows*$h)
$canvas = [Drawing.Graphics]::FromImage($sheet)
try {
    $canvas.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
    for ($i=0; $i -lt $keys.Length; $i++) {
        $sample = [Drawing.Image]::FromFile((Join-Path $dest ($keys[$i].Replace(':','_')+'.png')))
        try {
            if ($sample.Width -ne $w -or $sample.Height -ne $h) { throw 'Unexpected frame size' }
            $canvas.DrawImageUnscaled($sample,[int](($i%$cols)*$w),[int]([Math]::Floor($i/$cols)*$h))
        } finally { $sample.Dispose() }
    }
    $sheet.Save("$dest.png",[Drawing.Imaging.ImageFormat]::Png)
    Write-Output "SHEET $dest.png"
} finally { $canvas.Dispose(); $sheet.Dispose() }
