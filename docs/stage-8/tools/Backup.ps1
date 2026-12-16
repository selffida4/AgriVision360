param([switch]$RestoreCheck)
. "$PSScriptRoot\Environment.ps1"
$stamp=Get-Date -Format yyyyMMddHHmmss
$folder="$root\backups"
$base="$folder\eval-$stamp"
$source=$env:DB_DATABASE
$env:MYSQL_PWD=Read-EvaluationSecret db
$options=@('--no-defaults','--host=127.0.0.1','--port=33328','--user=root')
function Invoke-BackupSql($schema,$sql) {
    & "$bin\mysql.exe" @options -N -B $schema -e $sql
    Assert-EvaluationSuccess 'MySQL verification'
}
function Test-BackupFiles($schema,$path) {
    $list=@(Invoke-BackupSql $schema 'SELECT path,digest FROM listing_images')
    foreach ($entry in $list) {
        $name,$digest=$entry -split "\t"
        if ($name -notmatch '^listing-images/[0-9]+/[a-zA-Z0-9_.-]+$' -or (Get-FileHash -LiteralPath "$path\$name").Hash -ne $digest) { throw 'Missing or changed listing image' }
    }
    Write-Output "Verified $($list.Count) linked images"
}
New-Item -ItemType Directory -Force $folder | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
try {
    if (Test-Path "$base.sql") { throw 'Backup already exists' }
    & "$bin\mysqldump.exe" @options --single-transaction --no-tablespaces --set-gtid-purged=OFF --hex-blob "--result-file=$base.sql" $source
    Assert-EvaluationSuccess 'Snapshot'
    $files="$env:LARAVEL_STORAGE_PATH\app\private"
    Test-BackupFiles $source $files
    [IO.Compression.ZipFile]::CreateFromDirectory($files,"$base.zip")
    Get-FileHash "$base.sql","$base.zip" | Select-Object Hash,Path | ConvertTo-Json | Set-Content "$base.json"
    if ($RestoreCheck) {
        $other="agrivision360_restore_$stamp"
        Invoke-BackupSql $source "CREATE DATABASE $other CHARACTER SET utf8mb4"
        $sqlFile="$base.sql".Replace('\','/')
        Invoke-BackupSql $other "source $sqlFile"
        $restore="$root\$other"
        [IO.Compression.ZipFile]::ExtractToDirectory("$base.zip",$restore)
        Test-BackupFiles $other $restore
        $tables=@(Invoke-BackupSql $source 'SHOW TABLES')
        foreach ($table in $tables) {
            if ($table -notmatch '^\w+$') { throw 'Unexpected table' }
            $sum=@(Invoke-BackupSql $source "CHECKSUM TABLE $source.$table, $other.$table EXTENDED")
            $a=($sum[0] -split "\t")[1]
            $b=($sum[1] -split "\t")[1]
            if (!$a -or $a -eq 'NULL' -or $a -ne $b) { throw "Checksum differs for $table" }
        }
        Write-Output "$other matched $($tables.Count) table checksums"
    }
    $cutoff=(Get-Date).AddDays(-30)
    Get-ChildItem -LiteralPath $folder -File | Where-Object {
        $_.Name -match '^eval-\d{14}\.(sql|zip|json)$' -and $_.LastWriteTime -lt $cutoff
    } | ForEach-Object { Remove-Item -LiteralPath $_.FullName }
} finally { Remove-Item Env:MYSQL_PWD }
