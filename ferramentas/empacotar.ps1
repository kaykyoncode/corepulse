# Gera o executável standalone (CorePulse.exe) via PyInstaller e o instalador Windows via Inno Setup 6.
param(
    [string]$Versao = (Get-Date -Format 'yyyy.MM.dd'),
    [string]$PyInstallerExe = ''
)

$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
Push-Location $raiz
try {
    $python = (Get-Command python -ErrorAction Stop).Source
    $libs = Join-Path $raiz '.libs'
    if (-not (Test-Path -LiteralPath $libs)) {
        Write-Host 'Instalando dependências em .libs ...'
        & $python -m pip install --target $libs -r (Join-Path $raiz 'requirements.txt') --no-warn-script-location --quiet
        if ($LASTEXITCODE -ne 0) { throw "Falha ao instalar dependências. Código $LASTEXITCODE" }
    }

    if (-not $PyInstallerExe) {
        $cmd = Get-Command pyinstaller -ErrorAction SilentlyContinue
        if ($cmd) { $PyInstallerExe = $cmd.Source }
    }
    if (-not $PyInstallerExe) {
        $venv = Join-Path $env:TEMP 'corepulse-pyinstaller-venv'
        $venvPy = Join-Path $venv 'Scripts\python.exe'
        $venvPyInst = Join-Path $venv 'Scripts\pyinstaller.exe'
        if (-not (Test-Path -LiteralPath $venvPyInst)) {
            Write-Host "Preparando ambiente temporário do PyInstaller em $venv ..."
            & $python -m venv $venv
            if ($LASTEXITCODE -ne 0) { throw 'Falha ao criar venv temporária para PyInstaller.' }
            & $venvPy -m pip install --upgrade pip pyinstaller --quiet
            if ($LASTEXITCODE -ne 0) { throw 'Falha ao instalar PyInstaller.' }
        }
        $PyInstallerExe = $venvPyInst
    }

    $distApp = Join-Path $raiz 'dist\CorePulse'
    $buildDir = Join-Path $raiz 'build'
    if (Test-Path -LiteralPath $distApp) { Remove-Item -LiteralPath $distApp -Recurse -Force }
    if (Test-Path -LiteralPath $buildDir) { Remove-Item -LiteralPath $buildDir -Recurse -Force }

    $excludes = @(
        'PySide6.QtWebEngineCore', 'PySide6.QtWebEngineWidgets', 'PySide6.QtWebEngineQuick',
        'PySide6.QtMultimedia', 'PySide6.QtMultimediaWidgets', 'PySide6.QtQuick',
        'PySide6.QtQuickWidgets', 'PySide6.QtQml', 'PySide6.Qt3DCore', 'PySide6.Qt3DRender',
        'PySide6.QtCharts', 'PySide6.QtDataVisualization', 'PySide6.QtNetwork', 'PySide6.QtSql',
        'PySide6.QtOpenGL', 'PySide6.QtOpenGLWidgets', 'PySide6.QtPdf', 'PySide6.QtBluetooth',
        'PySide6.QtLocation', 'PySide6.QtPositioning', 'PySide6.QtSensors', 'PySide6.QtSerialPort',
        'PySide6.QtTest', 'PySide6.QtVirtualKeyboard', 'PySide6.QtWebChannel', 'PySide6.QtWebSockets',
        'PySide6.QtXml', 'PySide6.QtDesigner', 'PySide6.QtHelp', 'PySide6.QtPrintSupport',
        'PySide6.QtStateMachine', 'PySide6.QtScxml', 'PySide6.QtNfc', 'PySide6.QtTextToSpeech',
        'PySide6.QtRemoteObjects', 'PySide6.QtSpatialAudio', 'PySide6.QtHttpServer',
        'PySide6.QtGraphs', 'PySide6.QtGraphsWidgets', 'PySide6.QtQuick3D', 'PySide6.QtShaderTools',
        'PySide6.QtConcurrent', 'PySide6.QtDBus', 'PySide6.QtAxContainer',
        'tkinter', 'unittest', 'pydoc', 'doctest'
    )

    $pyArgs = @(
        '--noconfirm', '--clean', '--onedir', '--noconsole',
        '--name', 'CorePulse',
        '--icon', (Join-Path $raiz 'assets\icone.ico'),
        '--paths', $libs,
        '--paths', (Join-Path $raiz 'src'),
        '--hidden-import', 'corepulse.app',
        '--hidden-import', 'corepulse.coletores',
        '--hidden-import', 'corepulse.config',
        '--hidden-import', 'corepulse.icone',
        '--hidden-import', 'corepulse.modo_jogo',
        '--hidden-import', 'corepulse.modo_jogo_admin',
        '--hidden-import', 'corepulse.modo_jogo_ui',
        '--hidden-import', 'corepulse.temas',
        '--hidden-import', 'corepulse.widget',
        '--hidden-import', 'corepulse.winapi',
        '--hidden-import', 'PySide6.QtSvg'
    )
    foreach ($ex in $excludes) { $pyArgs += @('--exclude-module', $ex) }
    $pyArgs += (Join-Path $PSScriptRoot 'entrada_exe.py')

    Write-Host '1/3  Empacotando CorePulse.exe (PyInstaller) ...'
    & $PyInstallerExe @pyArgs
    if ($LASTEXITCODE -ne 0) { throw "Falha no PyInstaller. Código $LASTEXITCODE" }

    Write-Host '2/3  Copiando recursos (assets, fontes, temas) ...'
    $destAssets = Join-Path $distApp 'assets'
    $destFontes = Join-Path $distApp 'fontes'
    $destTemas = Join-Path $distApp 'temas'
    New-Item -Path $destAssets, $destFontes, $destTemas -ItemType Directory -Force | Out-Null

    Get-ChildItem -LiteralPath (Join-Path $raiz 'assets') -File | Where-Object { $_.Extension -in '.ico', '.png' } |
        Copy-Item -Destination $destAssets -Force
    Copy-Item -Path (Join-Path $raiz 'fontes\*') -Destination $destFontes -Force
    Copy-Item -Path (Join-Path $raiz 'temas\*.json') -Destination $destTemas -Force

    Write-Host '     Testando CorePulse.exe --migrar-config ...'
    $testProc = Start-Process -FilePath (Join-Path $distApp 'CorePulse.exe') -ArgumentList '--migrar-config' -Wait -PassThru
    if ($testProc.ExitCode -ne 0) { throw "CorePulse.exe falhou no smoke test (--migrar-config). Código $($testProc.ExitCode)" }

    Write-Host '3/3  Compilando instalador (Inno Setup 6) ...'
    $candidatos = @(
        (Get-Command iscc -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source),
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe')
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

    $iscc = $candidatos | Select-Object -First 1
    if (-not $iscc) {
        throw 'Inno Setup 6 (ISCC.exe) não encontrado. Instale com: winget install --id JRSoftware.InnoSetup --exact'
    }

    & $iscc "/DMyAppVersion=$Versao" (Join-Path $PSScriptRoot 'instalador.iss')
    if ($LASTEXITCODE -ne 0) { throw "Falha no Inno Setup. Código $LASTEXITCODE" }

    $saida = Join-Path $raiz 'dist\CorePulse-Instalador-Windows-x64.exe'
    Get-Item -LiteralPath $saida | Select-Object FullName, Length
    Get-FileHash -LiteralPath $saida -Algorithm SHA256 | Select-Object Algorithm, Hash
} finally {
    Pop-Location
}
