$ErrorActionPreference='Stop'
$name='AgriVision360-Evaluation-Backup'
if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) { throw 'Review the existing backup schedule before changing it' }
$action=New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File ""$PSScriptRoot\Backup.ps1"""
$user=[Security.Principal.WindowsIdentity]::GetCurrent().Name
$principal=New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$trigger=New-ScheduledTaskTrigger -Daily -At '03:00'
$settings=New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 15)
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Settings $settings -Principal $principal
Get-ScheduledTaskInfo -TaskName $name | Select-Object NextRunTime
