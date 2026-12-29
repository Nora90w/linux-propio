# Arma dist\ con Python oficial (firmado) + el programa en texto, sin PyInstaller.
$ErrorActionPreference = 'Stop'
$py = python -c "import sys; print(sys.base_prefix)"; $d = 'dist'; $v = python -c "import sys; print('%d%d' % sys.version_info[:2])"
New-Item -ItemType Directory -Force "$d\python\Lib\site-packages" | Out-Null
Copy-Item "$py\pythonw.exe", "$py\python3.dll", "$py\python$v.dll", "$py\vcruntime140.dll", "$py\vcruntime140_1.dll", "$py\LICENSE.txt" "$d\python"
Copy-Item "$py\DLLs", "$py\tcl" "$d\python" -Recurse
robocopy "$py\Lib" "$d\python\Lib" /E /XD site-packages test tests idlelib ensurepip turtledemo lib2to3 venv __pycache__ /NFL /NDL /NJH /NJS | Out-Null
Get-ChildItem "$d\python\tcl" | Where-Object { $_.Name -notin 'tcl8', 'tcl8.6', 'tk8.6' } | Remove-Item -Recurse -Force   # fuera lo de desarrollo (tix, nmake: sin firma)
Get-ChildItem "$d\python\DLLs" -Include _test*, _ctypes_test*, py.ico, pyc.ico -Recurse | Remove-Item
pip install -q --target "$d\python\Lib\site-packages" --platform any --only-binary=:all: requests   # solo Python puro
if ($LASTEXITCODE) { throw 'pip' }
Remove-Item "$d\python\Lib\site-packages\bin" -Recurse -ErrorAction SilentlyContinue
"Lib`nDLLs`nLib\site-packages`n" | Set-Content -NoNewline "$d\python\python$v._pth"   # aislado: ignora otro Python del equipo
Copy-Item windows\NorasKeyTikTok.py "$d\NorasKeyTikTok.pyw"
$logo = 'cachyos/archiso/airootfs/usr/share/icons/hicolor/256x256/apps/noras-build-logo.png'
Copy-Item $logo "$d\noras-build-logo.png"
pip install -q pillow; python -c "from PIL import Image; Image.open('$logo').convert('RGBA').save('$d/noras-key.ico', sizes=[(16,16),(32,32),(48,48),(256,256)])"
# Todo binario debe venir firmado y válido
$b = Get-ChildItem $d -Recurse -Include *.exe, *.dll, *.pyd
$mal = $b | Where-Object { (Get-AuthenticodeSignature $_).Status -ne 'Valid' }
"Binarios: $($b.Count), sin firma válida: $($mal.Count)"; $mal | ForEach-Object FullName
if ($mal) { throw 'Hay binarios sin firma válida' }
