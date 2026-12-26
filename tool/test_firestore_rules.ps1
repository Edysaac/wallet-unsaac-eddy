param([string]$WorkDirectory)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $projectRoot 'firebase.rules-test.json'
$suitePath = Join-Path $projectRoot 'test/firestore_rules/audit.cjs'
if (-not (Test-Path (Join-Path $projectRoot 'test/firestore_rules/node_modules/@firebase/rules-unit-testing'))) {
    throw 'Instala primero las dependencias: npm ci --prefix test/firestore_rules'
}
if (-not $WorkDirectory) {
    $WorkDirectory = Join-Path ([IO.Path]::GetTempPath()) ('wallet-rules-' + [guid]::NewGuid().ToString('N'))
}
$workPath = [IO.Path]::GetFullPath($WorkDirectory)
$rootPath = [IO.Path]::GetFullPath($projectRoot).TrimEnd('\')
if ($workPath -eq $rootPath -or $workPath.StartsWith($rootPath + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Usa una carpeta temporal fuera del proyecto para los archivos internos del emulador.'
}
New-Item -ItemType Directory -Force -Path $workPath | Out-Null
# Evita comillas anidadas en firebase.cmd cuando la ruta del proyecto tiene espacios.
$loader = 'require(' + ($suitePath | ConvertTo-Json -Compress) + ');'
Set-Content -LiteralPath (Join-Path $workPath 'suite.cjs') -Value $loader -Encoding UTF8
$previousJavaHome = $env:JAVA_HOME
$previousPath = $env:PATH
$studioJdk = 'C:/Program Files/Android/Android Studio/jbr'
try {
    if (Test-Path (Join-Path $studioJdk 'bin/java.exe')) {
        $env:JAVA_HOME = $studioJdk
        $env:PATH = (Join-Path $studioJdk 'bin') + ';' + $env:PATH
    }
    Push-Location $workPath
    try {
        # Solo proyecto demo, Firestore local y suite que rechaza hosts no locales.
        # No invoca firebase deploy ni usa firebase.json de producción.
        $testCommand = 'node suite.cjs'
        & firebase emulators:exec --only firestore --project demo-wallet-audit --config $configPath --non-interactive $testCommand
        $result = $LASTEXITCODE
        if ($result -ne 0) { throw "Pruebas de reglas fallaron (código $result)." }
    } finally {
        Pop-Location
    }
} finally {
    $env:JAVA_HOME = $previousJavaHome
    $env:PATH = $previousPath
}
