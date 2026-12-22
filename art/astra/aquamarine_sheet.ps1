# Compose only full-size, uncropped 390 x 844 captures from aquamarine_cards.gd.
# Pass -List to obtain the cards= parameter with the selected studio angles.
param(
    [string]$ShotDir,
    [string]$OutputDir = $PSScriptRoot,
    [switch]$List,
    [switch]$Proofs
)

$ErrorActionPreference = 'Stop'
$groups = @(
    @('Crystal habits',
      '2@0.065@0.14|Solitaire', '15|Pair', '7@0.065@0.145|Fan',
      '45|Stepped group', '25@-0.1@0.19|Crosswise growth', '30|Floater'),
    @('Legends of Copper Mountain',
      '9@0.065@0.145|Copper current', '27@0.065@0.145|Copper current',
      '22|Inland tide', '72@0.065@0.145|Inland tide',
      "44@0.065@0.145|Mistress' mantle", "99@0.065@0.145|Mistress' mantle"),
    @('Terminations and etching',
      '42|Atypical habit', '144|Atypical habit', '56@0.065@0.23|Tidal well',
      '46@0.065@0.135|Tidal well', '126|Rain flutes', '161|Rain flutes'),
    @('Inside the crystal',
      '35|Phantom', '36|Dendrite', '31|Iris veil', '129|Iris veil',
      '3|Rutile', '8|Rutile'),
    @('Inclusions, films and combinations',
      '18@-0.08@0.18|Enhydro', '187|Rainbow film', '20@0.065@0.145|Five traits',
      '53|Five traits', '104|Five traits', '235@0.065@0.145|Five traits'),
    @('Condition and life',
      '43@0.065@0.13|100   Pristine', '43-78@0.065@0.13|78   Fine',
      '43-59@0.065@0.13|59   Chipped', '43-32@0.065@0.13|32   Damaged',
      'life55@0.065@0.175|Life on albite', 'life70@0.065@0.175|Life on pegmatite')
)
$specs = foreach ($group in $groups) {
    foreach ($entry in $group[1..6]) { $entry.Split('|')[0] }
}
if ($List) { $specs -join ','; return }

Add-Type -AssemblyName System.Drawing
$highlight = @('7','9','72','43','235','life70')
$format = [System.Drawing.Imaging.PixelFormat]::Format24bppRgb
$png = [System.Drawing.Imaging.ImageFormat]::Png
$unit = [System.Drawing.GraphicsUnit]::Pixel
$normal = [System.Drawing.FontStyle]::Regular
$bold = [System.Drawing.FontStyle]::Bold

function New-AquaBrush([string]$hex) {
    [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml($hex))
}
$sky = New-AquaBrush '#91DFE2'
$gold = New-AquaBrush '#EAB679'
$white = New-AquaBrush '#F6F0DF'
$pale = New-AquaBrush '#C3CFD2'
$rule = New-AquaBrush '#2B4348'
$bg = [System.Drawing.ColorTranslator]::FromHtml('#0B181E')
$title = [System.Drawing.Font]::new('Georgia', 68, $normal, $unit)
$section = [System.Drawing.Font]::new('Segoe UI', 31, $bold, $unit)
$caption = [System.Drawing.Font]::new('Segoe UI', 23, $normal, $unit)
$meta = [System.Drawing.Font]::new('Segoe UI', 21, $bold, $unit)

function Add-AquaCard($canvas, [string]$name, [int]$left, [int]$top) {
    $file = Join-Path $ShotDir ($name + '.png')
    $image = [System.Drawing.Image]::FromFile($file)
    try {
        if ($image.Width -ne 390 -or $image.Height -ne 844) { throw "Wrong card size in $name" }
        $canvas.DrawImageUnscaled($image, $left, $top)
    } finally { $image.Dispose() }
}

# The hero strip intentionally has no captions or gutters.
$strip = [System.Drawing.Bitmap]::new(2340,844,$format)
$d = [System.Drawing.Graphics]::FromImage($strip)
for ($i=0; $i -lt 6; $i++) {
    Add-AquaCard $d $highlight[$i] ($i*390) 0
}
$d.Dispose()
$strip.Save((Join-Path $OutputDir 'final_aquamarine.png'),$png)
$strip.Dispose()

# The reference plate adds an index in the space between the screenshots.
$atlas = [System.Drawing.Bitmap]::new(2504,5910,$format)
$d = [System.Drawing.Graphics]::FromImage($atlas)
$d.Clear($bg)
$d.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$d.DrawString('Aquamarine', $title, $white, 26, 17)
$d.DrawString('COPPER MOUNTAIN', $meta, $gold, 444, 56)
$d.DrawString('33 SEEDS    /    36 REWARD CARDS', $meta, $sky, 2115, 58)
$d.FillRectangle($rule,32,118,2440,2)
for ($i=0; $i -lt $groups.Count; $i++) {
    $group = $groups[$i]
    $base = 136 + 958*$i
    $d.DrawString(('0' + ($i+1)), $meta, $gold, 31, ($base+17))
    $d.DrawString($group[0], $section, $white, 88, ($base+6))
    for ($j=0; $j -lt 6; $j++) {
        $parts = $group[$j+1].Split('|')
        $name = $parts[0].Split('@')[0]
        $number = $name.Replace('life','').Split('-')[0]
        $x = 32 + 410*$j
        $d.FillRectangle($rule,$x,($base+55),390,1)
        $d.DrawString(('#' + $number), $meta, $sky, $x, ($base+67))
        $d.DrawString($parts[1], $caption, $pale, ($x+84), ($base+64))
        Add-AquaCard $d $name $x ($base+104)
    }
}
$d.Dispose()
$atlas.Save((Join-Path $OutputDir 'genes_aquamarine.png'),$png)
if ($Proofs) {
    for ($i=0; $i -lt 6; $i++) {
        $rect = [System.Drawing.Rectangle]::new(0,(136+958*$i),2504,958)
        $band = $atlas.Clone($rect,$format)
        $band.Save((Join-Path $ShotDir ("proof_$i.png")),$png)
        $band.Dispose()
    }
}
$atlas.Dispose()
foreach ($item in @($title,$section,$caption,$meta,$sky,$white,$pale,$gold,$rule)) { $item.Dispose() }
