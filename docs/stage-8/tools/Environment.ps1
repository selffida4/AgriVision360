$ErrorActionPreference = 'Stop'
$root = Join-Path $env:LOCALAPPDATA 'AgriVision360-Evaluation'
$project = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$backend = Join-Path $project backend
$tools = Join-Path $env:TEMP 'agrivision360-stage1-tools'
$php = "$tools\php84\php.exe"
$bin = "$tools\mysql-8.4.13-winx64\bin"
$ssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
$env:OPENSSL_CONF='C:\Program Files\Git\usr\ssl\openssl.cnf'
$env:DB_HOST='127.0.0.1'
$env:DB_CONNECTION='mysql'
$env:DB_PORT='33328'
$env:DB_DATABASE='agrivision360_evaluation'
$env:DB_USERNAME='av_evaluation'
$env:APP_DEBUG='false'
$env:APP_ENV='evaluation'
$env:SESSION_DRIVER='file'
$env:CACHE_STORE='file'
$env:QUEUE_CONNECTION='sync'
$env:LARAVEL_STORAGE_PATH="$root\storage"
$env:MAIL_MAILER='smtp'
$env:MAIL_HOST='127.0.0.1'
$env:MAIL_PORT='19258'
$env:MAIL_FROM_ADDRESS='evaluation@agrivision.test'
$env:SESSION_SECURE_COOKIE='true'
$port = 8448
function Read-EvaluationSecret([string]$name) {
    return [Net.NetworkCredential]::new('',(Get-Content -LiteralPath "$root\$name.secure" | ConvertTo-SecureString)).Password
}
function New-EvaluationSecret([string]$name) {
    if (!(Test-Path "$root\$name.secure")) {
        $bytes = New-Object byte[] 32
        [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
        [Convert]::ToBase64String($bytes) | ConvertTo-SecureString -AsPlainText -Force | ConvertFrom-SecureString | Set-Content "$root\$name.secure"
    }
    return Read-EvaluationSecret $name
}
function Assert-EvaluationSuccess([string]$operation) {
    if ($LASTEXITCODE -ne 0) { throw "$operation failed ($LASTEXITCODE)" }
}
if (Test-Path "$root\app.secure") {
    $env:APP_KEY = 'base64:' + (Read-EvaluationSecret app)
    $env:DB_PASSWORD = Read-EvaluationSecret client
}
if (Test-Path "$root\address.txt") {
    $ip = (Get-Content "$root\address.txt").Trim()
    $env:APP_URL = "https://$($ip):$port"
}
