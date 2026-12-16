$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$blender = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
python textures.py
if ($LASTEXITCODE) { throw 'Texture build failed' }
& $blender -b --factory-startup --python-exit-code 1 -P script.py
if ($LASTEXITCODE) { throw 'Model build failed' }
python verify.py
if ($LASTEXITCODE) { throw 'GLB validation failed' }
& $blender -b --factory-startup --python-exit-code 1 -P collision.py
if ($LASTEXITCODE) { throw 'Clearance validation failed' }
python compare.py
if ($LASTEXITCODE) { throw 'Comparison failed' }
Write-Output 'DONE'
