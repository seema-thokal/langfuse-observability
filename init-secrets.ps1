# Creates local secrets once. Existing .env is deliberately preserved because
# changing database credentials after volumes are initialized breaks login.
$ErrorActionPreference = 'Stop'
$destination = Join-Path $PSScriptRoot '.env'
if (Test-Path -LiteralPath $destination) {
    Write-Host '.env already exists; leaving it unchanged.'
    exit 0
}

function New-HexSecret([int] $bytes) {
    $buffer = New-Object byte[] $bytes
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($buffer) } finally { $rng.Dispose() }
    return [BitConverter]::ToString($buffer).Replace('-', '').ToLowerInvariant()
}

$postgresPassword = New-HexSecret 16
$lines = @(
    '# Generated local credentials. Do not commit or share this file.'
    'LANGFUSE_IMAGE_TAG=4'
    "POSTGRES_PASSWORD=$postgresPassword"
    "DATABASE_URL=postgresql://postgres:$postgresPassword@postgres:5432/postgres"
    "SALT=$(New-HexSecret 16)"
    "ENCRYPTION_KEY=$(New-HexSecret 32)"
    "NEXTAUTH_SECRET=$(New-HexSecret 32)"
    "CLICKHOUSE_PASSWORD=$(New-HexSecret 16)"
    "REDIS_AUTH=$(New-HexSecret 16)"
    "MINIO_ROOT_PASSWORD=$(New-HexSecret 16)"
)
[IO.File]::WriteAllLines($destination, $lines, [Text.UTF8Encoding]::new($false))
Write-Host 'Created .env with random local credentials.'
