param([Parameter(Mandatory)][ipaddress]$Address)
. "$PSScriptRoot\Environment.ps1"
$ip = $Address.IPAddressToString
if ($ip -notmatch '^(192\.168\.|10\.|172\.(1[6-9]|2\d|3[01])\.)' -or !(Get-NetIPAddress -IPAddress $ip)) { throw 'Use this PC private LAN address' }
if (!(Test-Path "$root\db.secure")) { throw 'Prepare the isolated MySQL instance first' }
foreach ($path in 'storage\app\private','storage\framework\sessions','storage\framework\views','storage\framework\cache\data','storage\logs','mail','tls') {
    New-Item -ItemType Directory "$root\$path" -Force | Out-Null
}
$env:APP_KEY = 'base64:' + (New-EvaluationSecret app)
$env:DB_PASSWORD = New-EvaluationSecret client
$env:MYSQL_PWD = Read-EvaluationSecret db
try {
    "CREATE USER IF NOT EXISTS 'av_evaluation'@'127.0.0.1' IDENTIFIED BY '$env:DB_PASSWORD'; GRANT SELECT,INSERT,UPDATE,DELETE ON agrivision360_evaluation.* TO 'av_evaluation'@'127.0.0.1';" | & "$bin\mysql.exe" --no-defaults '--host=127.0.0.1' -P33328 -uroot
    Assert-EvaluationSuccess 'Provision application account'
} finally { Remove-Item Env:MYSQL_PWD }
$env:AV_STORE_PASS = New-EvaluationSecret signing
if (!(Test-Path "$root\eval.p12")) {
    & "$env:JAVA_HOME\bin\keytool.exe" -genkeypair -alias evaluation -keyalg RSA -keysize 3072 -validity 3650 -keystore "$root\eval.p12" -storetype PKCS12 -storepass:env AV_STORE_PASS -dname "CN=AgriVision360 FYP Evaluation"
    Assert-EvaluationSuccess 'Local evaluation signing key'
}
Remove-Item Env:AV_STORE_PASS
Push-Location "$root\tls"
try {
    $env:AV_CA_PASS = New-EvaluationSecret issuer
    if (!(Test-Path ca.key)) {
        & $ssl req -x509 -newkey rsa:3072 -passout env:AV_CA_PASS -keyout ca.key -out ca.pem -days 730 -subj '/CN=AgriVision360 Evaluation CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign'
        Assert-EvaluationSuccess 'Private evaluation issuer'
    }
    "subjectAltName=IP:$ip`nextendedKeyUsage=serverAuth`nbasicConstraints=CA:FALSE" | Set-Content server.ext -Encoding ascii
    if (!(Test-Path server.key)) {
        & $ssl genrsa -out server.key 3072
        Assert-EvaluationSuccess 'TLS key'
    }
    & $ssl req -new -key server.key -out request.csr -subj "/CN=$ip"
    Assert-EvaluationSuccess 'TLS request'
    & $ssl x509 -req -in request.csr -CA ca.pem -CAkey ca.key -passin env:AV_CA_PASS -CAcreateserial -out server.pem -days 180 -sha256 -extfile server.ext
    Assert-EvaluationSuccess 'Sign certificate'
    & $ssl verify -CAfile ca.pem -verify_ip $ip server.pem
    Assert-EvaluationSuccess 'Verify IP identity'
    $ip | Set-Content "$root\address.txt" -Encoding ascii
} finally {
    Remove-Item Env:AV_CA_PASS
    Pop-Location
}
