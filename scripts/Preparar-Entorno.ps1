# Genera una configuracion local solo en instalaciones nuevas.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$target = Join-Path $root '.env'
if (Test-Path -LiteralPath $target) {
    Write-Output 'Se conserva el .env existente.'
    return
}
$config = [IO.File]::ReadAllText((Join-Path $root '.env.example'))
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
try {
    foreach ($key in 'JWT_SECRET','INTERNAL_API_KEY','SEED_PASSWORD') {
        $bytes = New-Object byte[] 32
        $rng.GetBytes($bytes)
        $value = [BitConverter]::ToString($bytes).Replace('-','')
        $config = $config.Replace("$key=", "$key=$value")
    }
} finally { $rng.Dispose() }
$file = [IO.File]::Open($target, 'CreateNew', 'Write')
try {
    $data = [Text.Encoding]::UTF8.GetBytes($config)
    $file.Write($data,0,$data.Length)
} finally { $file.Dispose() }
Write-Output 'Se creo .env con tres valores independientes.'
