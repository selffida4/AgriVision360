. "$PSScriptRoot\Environment.ps1"
$cert = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$root\tls\ca.pem"))
$signer = 'C:\androidsdk\Sdk\build-tools\36.0.0\apksigner.bat'
Push-Location "$project\mobile"
try {
    flutter build apk --release --build-number=10 "--dart-define=API_BASE_URL=$env:APP_URL/api/v1" "--dart-define=FYP_EVALUATION_CA=$cert"
    Assert-EvaluationSuccess 'Flutter release build'
    $dest = "$project\mobile\build\stage8-review"
    New-Item -ItemType Directory -Force $dest | Out-Null
    $file = "$dest\AgriVision360-FYP-1.0.0-10.apk"
    $env:AV_STORE_PASS = Read-EvaluationSecret signing
    & $signer sign --ks "$root\eval.p12" --ks-key-alias evaluation --ks-pass env:AV_STORE_PASS --out $file 'build\app\outputs\flutter-apk\app-release.apk'
    Assert-EvaluationSuccess 'Sign APK'
    & $signer verify --verbose --print-certs $file
    Assert-EvaluationSuccess 'Verify APK'
    $metadata = & 'C:\androidsdk\Sdk\build-tools\36.0.0\aapt.exe' dump badging $file
    if ($metadata -notcontains "application-label:'AgriVision360 Evaluation'") { throw 'Missing evaluation label' }
    Get-FileHash $file | Format-List
} finally {
    Remove-Item Env:AV_STORE_PASS -ErrorAction SilentlyContinue
    Pop-Location
}
