# Run only on a trusted LAN. No changes to the installed XAMPP site or trust store.
. "$PSScriptRoot\Environment.ps1"
if (!(Get-NetIPAddress -IPAddress $ip)) { throw 'Wi-Fi address changed. Prepare and rebuild.' }
if (!(Get-NetTCPConnection -LocalPort 33328 -State Listen -ErrorAction SilentlyContinue)) {
    Start-Process "$bin\mysqld.exe" -WindowStyle Hidden -ArgumentList "--no-defaults --datadir=""$root\mysql"" --bind-address=127.0.0.1 --port=33328 --mysqlx=OFF --log-error=stage8.log"
    Start-Sleep 5
}
$env:MYSQL_PWD=$env:DB_PASSWORD
try {
    & "$bin\mysql.exe" --no-defaults '--host=127.0.0.1' -P33328 -uav_evaluation -N agrivision360_evaluation -e 'SELECT COUNT(*) FROM migrations'
    Assert-EvaluationSuccess 'Check isolated database'
} finally { Remove-Item Env:MYSQL_PWD }
$apache='C:\xampp\apache'
$dir=$root.Replace('\','/')
@"
ServerRoot "C:/xampp/apache"
ServerName $ip
Listen $($ip):$port
PidFile "$dir/apache.pid"
ErrorLog "$dir/apache-error.log"
LogLevel warn
ServerTokens Prod
ServerSignature Off
LoadModule authz_core_module modules/mod_authz_core.so
LoadModule authz_host_module modules/mod_authz_host.so
LoadModule ssl_module modules/mod_ssl.so
LoadModule proxy_module modules/mod_proxy.so
LoadModule proxy_http_module modules/mod_proxy_http.so
LoadModule headers_module modules/mod_headers.so
<Directory />
    Require all denied
</Directory>
ProxyRequests Off
SSLProtocol -all +TLSv1.2 +TLSv1.3
SSLEngine On
SSLCertificateFile "$dir/tls/server.pem"
SSLCertificateKeyFile "$dir/tls/server.key"
SSLSessionCache none
RequestHeader unset Forwarded
RequestHeader unset X-Forwarded-For
ProxyAddHeaders On
Header always set Cache-Control "no-store"
<LocationMatch "^/(api/v1/|password/reset$)">
    Require ip $ip
    Require local
    Require ip $($ip.Substring(0,$ip.LastIndexOf('.'))).0/24
    LimitRequestBody 3145728
</LocationMatch>
ProxyPass /api/v1/ http://127.0.0.1:18388/api/v1/
ProxyPass /password/reset http://127.0.0.1:18388/password/reset
"@ | Set-Content -Encoding ascii "$root\evaluation.conf"
$conf = "-f ""$root\evaluation.conf"""
& "$apache\bin\httpd.exe" -t -f "$root\evaluation.conf"
Assert-EvaluationSuccess 'Apache TLS configuration'
if (Get-NetTCPConnection -State Listen -LocalPort 18388,8448 -ErrorAction SilentlyContinue) { throw 'Evaluation ports already in use. Verify running services.' }
$web=Start-Process $php -PassThru -WindowStyle Hidden -WorkingDirectory $backend -ArgumentList '-d zend_extension=php_opcache.dll -d opcache.enable_cli=1 -S 127.0.0.1:18388 -t public public/index.php'
$web.Id | Set-Content "$root\web.pid"
$scheduler=Start-Process $php -PassThru -WindowStyle Hidden -WorkingDirectory $backend -ArgumentList 'artisan schedule:work'
$scheduler.Id | Set-Content "$root\scheduler.pid"
Remove-Item Env:DB_PASSWORD,Env:APP_KEY
Start-Process "$apache\bin\httpd.exe" -WindowStyle Hidden -ArgumentList $conf
Start-Sleep 3
'' | & "$ssl" s_client -connect "$($ip):$port" -verify_ip $ip -verify_return_error -CAfile "$root\tls\ca.pem" -brief
Assert-EvaluationSuccess 'Check HTTPS'
