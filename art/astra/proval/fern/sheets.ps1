# Windows PowerShell, from the worktree root after cards.gd has run.
# The images are unscaled crops of the actual 390x844 game viewport.
param([string]$Series='cards')
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference='Stop'
$Root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$Photos=Join-Path $PSScriptRoot 'tmp'
$Table=@(
    'Plume|62'
    'Thicket|156'
    'Crozier|143'
    'Maidenhair|44'
    'Ginkgo|529'
    'Dawn redwood|47'
    'Horsetail|37'
    'Palm|14'
    'Annularia|207'
    'Lepidodendron|194'
    'Part and counterpart|31'
    'Part and counterpart|53'
    'Pyrite|7'
    'Pyrite|20'
    'White mica|24'
    'White mica|80'
    'Copper|23'
    'Copper|28'
    'Rainbow film|64'
    'Rainbow film / ammolite|352'
    'Damselfly|17'
    'Damselfly|129'
    'Pyrite cubes|163'
    'Pyrite cubes|177'
    'Dendrite|176'
    'Dendrite|216'
    'Druzy|49'
    'Druzy|54'
    'Atypical habit|41'
    'Atypical habit|141'
    'Reprise|5'
    'Reprise|119'
    'Three genes|56'
    'Three genes|248'
    'Four genes|260'
    'Three genes|408'
    'Whole / 100|11'
    'Slight wear / 80|11_80'
    'Chipped / 60|11_60'
    'Broken / 35|11_35'
    'Living edge|live44'
    'Living edge|live110'
)
$Legacy=@(19,45,11,146,31,5)
$Margin=30
$Pitch=380
$Top=128
$Row=716
$Bounds=[Drawing.Rectangle]::new(10,98,370,648)
$Format=[Drawing.Imaging.PixelFormat]::Format24bppRgb

function New-FernBrush([string]$Hex) {
    return [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($Hex))
}
$Ivory=New-FernBrush '#F2E8D0'
$Gold=New-FernBrush '#D6B678'
$Silver=New-FernBrush '#BBCCC7'
$Rule=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#45504B'),1)
$Title=[Drawing.Font]::new('Georgia',54,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
$Label=[Drawing.Font]::new('Segoe UI Semibold',22,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
$Caption=[Drawing.Font]::new('Segoe UI',21,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)
$Code=[Drawing.Font]::new('Consolas',20,[Drawing.FontStyle]::Regular,[Drawing.GraphicsUnit]::Pixel)

function Write-FernSheet([bool]$Compare) {
    $Rows=if($Compare){2}else{7}
    $Page=[Drawing.Bitmap]::new(2*$Margin+6*$Pitch-10,$Rows*$Row+$Top+12,$Format)
    $Art=[Drawing.Graphics]::FromImage($Page)
    $Art.Clear([Drawing.ColorTranslator]::FromHtml('#0F181B'))
    $Art.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $Art.DrawString('Fossil Fern',$Title,$Ivory,$Margin-3,23)
    $Subtitle=if($Compare){'The same six finds across two versions'}else{'Ten plant layouts, mineral replacements and companions'}
    $Art.DrawString($Subtitle,$Caption,$Silver,438,56)
    $Mark=if($Compare){'BEFORE   /   AFTER'}else{'42 GAME CARDS'}
    $Art.DrawString($Mark,$Code,$Gold,$Page.Width-$Margin-$Art.MeasureString($Mark,$Code).Width,60)
    $Art.DrawLine($Rule,$Margin,109,($Page.Width-$Margin),109)
    $Old=if($Compare){[Drawing.Bitmap]::new((Join-Path $Root 'final_fern.png'))}else{$null}
    for($i=0;$i -lt ($Rows*6);$i++) {
        $Column=$i%6
        $X=$Margin+$Column*$Pitch
        $Y=$Top+[Math]::Floor($i/6)*$Row
        if($Compare) {
            $Tag=if($i -lt 6){'Before'}else{'After'}
            $Job=[string]$Legacy[$Column]
        } else {
            $Tag,$Job=$Table[$i].Split('|')
        }
        $Seed=$Job.Replace('live','').Split('_')[0]
        $CodeText="#$Seed"
        $Art.DrawString($Tag,$Label,$Gold,$X+2,$Y+2)
        $Art.DrawString($CodeText,$Code,$Silver,$X+368-$Art.MeasureString($CodeText,$Code).Width,$Y+6)
        $SourceRect=[Drawing.Rectangle]::new($Bounds.X,$Bounds.Y,$Bounds.Width,$Bounds.Height)
        $Source=$Old
        if($Compare -and $i -lt 6) {
            $SourceRect.X+=390*$Column
        } else {
            $Source=[Drawing.Bitmap]::new((Join-Path $Photos ($Series+'_'+$Job+'.png')))
            if($Source.Width -ne 390 -or $Source.Height -ne 844) {throw "Wrong game resolution for $Job"}
        }
        $Card=$Source.Clone($SourceRect,$Format)
        $Art.DrawImageUnscaled($Card,[int]$X,[int]($Y+42))
        $Card.Dispose()
        if(-not ($Compare -and $i -lt 6)){$Source.Dispose()}
    }
    if($null -ne $Old){$Old.Dispose()}
    $Art.Dispose()
    $Name=if($Compare){'iter2_fern_before'}else{'iter2_fern'}
    $Path=Join-Path $Root ($Name+'.png')
    $Page.Save($Path,[Drawing.Imaging.ImageFormat]::Png)
    Write-Output "$Name $($Page.Width) x $($Page.Height)"
    $Small=[Drawing.Bitmap]::new(1210,[int](1210*$Page.Height/$Page.Width),$Format)
    $G=[Drawing.Graphics]::FromImage($Small)
    $G.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $G.DrawImage($Page,0,0,$Small.Width,$Small.Height)
    $G.Dispose()
    $Small.Save((Join-Path $Photos ($Name+'-proof.png')),[Drawing.Imaging.ImageFormat]::Png)
    $Small.Dispose()
    $Page.Dispose()
}

if($Table.Count -ne 42){throw 'Expected exactly 42 cards.'}
Write-FernSheet $false
Write-FernSheet $true
foreach($Item in @($Title,$Label,$Caption,$Code,$Gold,$Silver,$Ivory,$Rule)){$Item.Dispose()}
