$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$targetEnv = Join-Path $projectRoot '.env'
if (Test-Path -LiteralPath $targetEnv) {
    Write-Host '.env ya existe; se conserva la configuración actual.'
    exit 0
}
function New-LocalSecret {
    $randomBytes = New-Object byte[] 32
    $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $generator.GetBytes($randomBytes) } finally { $generator.Dispose() }
    return ([BitConverter]::ToString($randomBytes)).Replace('-', '').ToLowerInvariant()
}
$settingsText = "DB_PASSWORD=$(New-LocalSecret)`nJWT_SECRETO=$(New-LocalSecret)`nAPI_PORT=8000`nAPI_BIND=127.0.0.1`n"
[IO.File]::WriteAllText($targetEnv, $settingsText, [Text.UTF8Encoding]::new($false))
Write-Host '.env creado con claves aleatorias. Ejecuta: docker compose up --build -d --wait'
