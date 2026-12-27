# Assemble the unretouched game captures from hauyne_card.gd at native size.
# Run with Windows PowerShell. Captures and the studio detail live in hauyne_work.
param([string]$Source = (Join-Path $PSScriptRoot 'hauyne_work'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$OutDir = Split-Path $PSScriptRoot -Parent
$Unit = [Drawing.GraphicsUnit]::Pixel
$Font = [Drawing.FontStyle]::Regular
$Strong = [Drawing.FontStyle]::Bold
$Title = [Drawing.Font]::new('Georgia', 53, $Strong, $Unit)
$Section = [Drawing.Font]::new('Segoe UI', 27, $Strong, $Unit)
$Small = [Drawing.Font]::new('Segoe UI', 22, $Font, $Unit)
$Num = [Drawing.Font]::new('Segoe UI', 22, $Strong, $Unit)
$Gold = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#EAC78C'))
$Paper = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#EBF0F6'))
$Ice = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#8DBAE1'))
$Rule = [Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#334458'),1)
$Width = 2506
$Left = 38
$Stride = 408
$Top = 118
$Row = 956

function Start-HauyneSheet([int]$Count, [string]$Heading, [string]$Legend) {
    $script:Canvas = [Drawing.Bitmap]::new($Width,($Top+$Count*$Row+18),[Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $script:Gfx = [Drawing.Graphics]::FromImage($Canvas)
    $Gfx.Clear([Drawing.ColorTranslator]::FromHtml('#0C131D'))
    $Gfx.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $Gfx.DrawString($Heading,$Title,$Paper,($Left-3),26)
    $tw = $Gfx.MeasureString($Legend,$Small).Width
    $Gfx.DrawString($Legend,$Small,$Ice,($Width-$Left-$tw),55)
}

function Write-HauyneRow([int]$N, [string]$Name, [string[]]$Items, [string]$Detail = '') {
    $Y = $Top+$Row*$N
    $Gfx.DrawLine($Rule,$Left,$Y,($Width-$Left),$Y)
    $Gfx.DrawString(('0'+($N+1)),$Section,$Ice,($Left-1),($Y+10))
    $Gfx.DrawString($Name,$Section,$Gold,($Left+53),($Y+10))
    for ($i=0; $i -lt $Items.Length; $i++) {
        $parts = $Items[$i].Split('|')
        $file = $parts[0]
        $seed = $parts[1]
        $label = $parts[2]
        $x = $Left+$Stride*$i
        $Gfx.DrawString(('№ '+$seed),$Num,$Ice,($x-2),($Y+50))
        $Gfx.DrawString($label,$Small,$Paper,($x+98),($Y+50))
        if ($file -eq 'old') {
            $from = [Drawing.Rectangle]::new(($i*390),0,390,844)
            $card = $Old.Clone($from,$Old.PixelFormat)
        } else {
            $card = [Drawing.Bitmap]::new((Join-Path $Source ($file+'.png')))
        }
        if ($card.Width -ne 390 -or $card.Height -ne 844) { throw "Bad capture $file" }
        $Gfx.DrawImageUnscaled($card,$x,($Y+86))
        $card.Dispose()
    }
    if ($Detail) {
        $x = $Left+4*$Stride
        $Gfx.DrawString('№ 1',$Num,$Ice,$x,($Y+50))
        $Gfx.DrawString('Зажившие трещины в толще кристалла  ·  крупный план',$Small,$Paper,($x+98),($Y+50))
        $frame = [Drawing.Bitmap]::new((Join-Path $Source ($Detail+'.png')))
        $clip = [Drawing.Rectangle]::new(27,4,798,844)
        $detailPic = $frame.Clone($clip,$frame.PixelFormat)
        $Gfx.DrawImageUnscaled($detailPic,$x,($Y+86))
        $detailPic.Dispose()
        $frame.Dispose()
    }
}

function Save-HauyneSheet([string]$Path) {
    $Gfx.Dispose()
    $Canvas.Save((Join-Path $OutDir $Path),[Drawing.Imaging.ImageFormat]::Png)
    Write-Output "$Path   $($Canvas.Width) × $($Canvas.Height)"
    $Canvas.Dispose()
}

Start-HauyneSheet 6 'Гаюин   /   Haüyne' 'GEMCORE     ·     ASTRA     /     02                                      34 игровые карточки     +     1 крупный план'
Write-HauyneRow 0 'Обычные находки' @(
    'picks_1|1|Vent','picks_8|8|Fault','picks_7|7|Saddle','picks_56|56|Chimney','picks_157|157|Caldera','picks_52|52|Resorbed')
Write-HauyneRow 1 'Зоны роста, фантом и кристаллы второй генерации' @(
    'traits_27|27|Zoned','traits_43|43|Zoned','traits_41|41|Phantom','picks_83|83|Phantom','traits_94|94|Druzy','traits_96|96|Druzy')
Write-HauyneRow 2 'Плёнка на гранях, внутренняя вуаль и живая друза' @(
    'traits_20|20|Rainbow film','traits_68|68|Rainbow film','traits_11|11|Iris veil','traits_57|57|Iris veil','combined_35|35|Living druse','combined_331|331|Living druse')
Write-HauyneRow 3 'Необычный габитус, свободный рост и обратный дождь' @(
    'traits_136|136|Atypical habit','traits_148|148|Atypical habit','traits_26|26|Floater','traits_79|79|Floater','picks_86_f5|86|Upward rain','picks_129_f1|129|Upward rain')
Write-HauyneRow 4 'Сочетания признаков и две находки с растениями и бабочками' @(
    'combined_50|50|Три признака','combined_197|197|Три признака','combined_1563|1563|Три признака','combined_98|98|Три признака','garden_1_f2|1|Горечавки и аполлоны','garden_18_f6|18|Лилии и грибы')
Write-HauyneRow 5 'Один камень в четырёх состояниях' @(
    'wear1_1|1|100   Целый','wear1_1_77|1|77   Лёгкий износ','wear1_1_60|1|60   Со сколом','wear1_1_33|1|33   Разбитый') 'macro_1_0'
Save-HauyneSheet 'iter2_hauyne.png'

$Old = [Drawing.Bitmap]::new((Join-Path $OutDir 'final_hauyne.png'))
Start-HauyneSheet 2 'Гаюин   /   До и после' 'GEMCORE     ·     ASTRA     /     02                                      Шесть пар с одинаковыми семенами'
Write-HauyneRow 0 'Первая итерация' @(
    'old|15|Cold fire','old|16|Resorbed','old|13|Lagoon и Overgrowth','old|204|Caldera','old|83|Rime','old|86|Upward rain')
Write-HauyneRow 1 'Вторая итерация' @(
    'picks_15|15|Vent','picks_16|16|Resorbed и Rainbow film','picks_13|13|Zoned и Druzy','picks_204|204|Caldera','picks_83|83|Phantom','picks_86_f4|86|Upward rain')
Save-HauyneSheet 'iter2_hauyne_before.png'
$Old.Dispose()
foreach ($item in @($Rule,$Ice,$Paper,$Gold,$Title,$Section,$Small,$Num)) { $item.Dispose() }
