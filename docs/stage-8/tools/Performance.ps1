. "$PSScriptRoot\Environment.ps1"
$env:AV_LOAD_SCHEMA='agrivision360_perf_' + (Get-Date -Format yyyyMMddHHmmss)
$env:DB_DATABASE=$env:AV_LOAD_SCHEMA
$env:DB_USERNAME='root'
$env:DB_PASSWORD=Read-EvaluationSecret db
$env:APP_ENV='testing'
$env:SESSION_DRIVER='array'
$env:CACHE_STORE='array'
$env:MAIL_MAILER='array'
$workers=@()
Push-Location $backend
try {
    if (Get-NetTCPConnection -State Listen -LocalPort (18340..18343) -ErrorAction SilentlyContinue) { throw 'Performance ports already in use' }
    & $php tests/Performance/marketplace_load.php seed
    Assert-EvaluationSuccess 'Seed'
    foreach ($p in 18340..18343) {
        $workers+=Start-Process $php -PassThru -WindowStyle Hidden -WorkingDirectory $backend -ArgumentList "-d zend_extension=php_opcache.dll -d opcache.enable_cli=1 -S 127.0.0.1:$p -t public public/index.php"
    }
    Start-Sleep 3
    $json=& $php tests/Performance/marketplace_load.php run
    Assert-EvaluationSuccess 'Measurement'
    $report=$json | ConvertFrom-Json
    $report.measured
    $report.failures | Select-Object -First 3
    if ($report.measured.n -ne 450 -or $report.failures.Count -gt 0) { throw 'Unsuccessful requests' }
    $json | Set-Content "$PSScriptRoot\..\performance.json" -Encoding ascii
} finally {
    foreach ($worker in $workers) { if (!$worker.HasExited) { $worker.Kill() } }
    Pop-Location
}
