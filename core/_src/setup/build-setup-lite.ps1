# Сборка установщика LITE. Результат — «ZapretStudio2.7.1 LITE.exe» на рабочем столе.
# В архив идёт только оболочка: движок и стратегии установщик берёт из папки пользователя.
$ErrorActionPreference = 'Stop'

$here = $PSScriptRoot
$src  = Split-Path -Parent $here
$proj = Split-Path -Parent (Split-Path -Parent $src)
$ico  = Join-Path $src 'launcher\app.ico'
$exe  = Join-Path $proj 'Zapret Studio 2.7.1.exe'
$core = Join-Path $proj 'core'

$env:PATH = 'C:\Program Files\Rust stable GNU 1.100\bin;C:\Users\assad\tools\mingw64\bin;' + $env:PATH

if (-not (Test-Path -LiteralPath $exe)) { throw "нет запускатора: $exe" }
if (-not (Test-Path -LiteralPath $core)) { throw "нет папки core: $core" }

Write-Host '[1/4] значок и обвязка'
$rc = Join-Path $here 'stub-lite.rc'
$icoRc = $ico.Replace('\', '/')
$rcLines = @(
    '1 ICON "' + $icoRc + '"'
    ''
    '1 VERSIONINFO'
    'FILEVERSION 2,7,1,0'
    'PRODUCTVERSION 2,7,1,0'
    'FILEFLAGSMASK 0x3fL'
    'FILEFLAGS 0x0L'
    'FILEOS 0x40004L'
    'FILETYPE 0x1L'
    'FILESUBTYPE 0x0L'
    'BEGIN'
    '    BLOCK "StringFileInfo"'
    '    BEGIN'
    '        BLOCK "040904b0"'
    '        BEGIN'
    '            VALUE "CompanyName", "dadramus"'
    '            VALUE "FileDescription", "Zapret Studio 2.7.1 LITE setup"'
    '            VALUE "FileVersion", "2.7.1.0"'
    '            VALUE "InternalName", "ZapretStudioSetupLite"'
    '            VALUE "LegalCopyright", "(c) 2026 dadramus"'
    '            VALUE "OriginalFilename", "ZapretStudio2.7.1 LITE.exe"'
    '            VALUE "ProductName", "Zapret Studio LITE"'
    '            VALUE "ProductVersion", "2.7.1"'
    '        END'
    '    END'
    '    BLOCK "VarFileInfo"'
    '    BEGIN'
    '        VALUE "Translation", 0x409, 1200'
    '    END'
    'END'
)
Set-Content -LiteralPath $rc -Value $rcLines -Encoding ASCII
& windres $rc -O coff -o (Join-Path $here 'stub-lite.o')
if ($LASTEXITCODE -ne 0) { throw 'windres не смог собрать ресурс' }

$stub = Join-Path $here 'stub-lite.exe'
$obj  = Join-Path $here 'stub-lite.o'
$srcf = Join-Path $here 'stub-lite.rs'
& rustc $srcf --edition 2021 `
    -C opt-level=z -C lto=fat -C codegen-units=1 -C panic=abort -C strip=symbols `
    -C "link-arg=$obj" `
    -o $stub
if ($LASTEXITCODE -ne 0) { throw 'rustc не смог собрать обвязку' }
Write-Host ('      обвязка: {0:N0} КБ' -f ((Get-Item -LiteralPath $stub).Length / 1KB))

Write-Host '[2/4] упаковка оболочки'
$stage = Join-Path $env:TEMP ('zs-lite-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $stage -Force | Out-Null
try {
    Copy-Item -LiteralPath $exe -Destination $stage -Force
    Copy-Item -LiteralPath $core -Destination $stage -Recurse -Force

    # оболочка без движка, списков и стратегий
    foreach ($drop in @('_src', 'bin', 'lists', 'strategies', 'lua')) {
        $p = Join-Path $stage ('core\' + $drop)
        Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue
    }

    $zip = Join-Path $here 'payload-lite.zip'
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -CompressionLevel Optimal

    $files = Get-ChildItem -LiteralPath $stage -Recurse -File | Measure-Object -Property Length -Sum
    $rawMb = ($files.Sum / 1MB)
    $zipMb = ((Get-Item -LiteralPath $zip).Length / 1MB)
    Write-Host ('      файлов: {0}, было {1:N1} МБ, архив {2:N1} МБ' -f $files.Count, $rawMb, $zipMb)
} finally {
    Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host '[3/4] склейка'
$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'ZapretStudio2.7.1 LITE.exe'
$stubBytes = [IO.File]::ReadAllBytes($stub)
$zipBytes  = [IO.File]::ReadAllBytes($zip)

$fs = [IO.File]::Create($out)
try {
    $fs.Write($stubBytes, 0, $stubBytes.Length)
    $offset = [uint64]$stubBytes.Length
    $fs.Write($zipBytes, 0, $zipBytes.Length)
    $footer = [Text.Encoding]::ASCII.GetBytes('ZSPAYLOD') +
              [BitConverter]::GetBytes($offset) +
              [BitConverter]::GetBytes([uint64]$zipBytes.Length)
    $fs.Write($footer, 0, $footer.Length)
} finally {
    $fs.Close()
}

Write-Host '[4/4] готово'
$size = (Get-Item -LiteralPath $out).Length
Write-Host ('      {0}' -f $out)
Write-Host ('      {0:N1} МБ' -f ($size / 1MB))

Remove-Item -LiteralPath (Join-Path $here 'stub-lite.o') -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
