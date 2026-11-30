# 「GTA Temp Guard」 사용자 예약 작업을 등록하고 바로 띄운다. 관리자 권한 없이 현재 사용자로 돈다.
# 로그온 때 뜨고 실행 시간 제한이 없다. 작업이 띄우는 것은 지킴이이고, 온도를 읽는 본체가 죽으면 지킴이가 다시 띄운다.
# 지킴이까지 죽은 경우를 위해 5분마다 도는 트리거를 하나 더 둔다. 이미 돌고 있으면 새로 띄우지 않으므로(IgnoreNew)
# 평소에는 아무 일도 하지 않는다. 「실패 시 재시작」 설정만으로는 1130 에 죽은 뒤 다시 뜨지 않았다.
$script = Join-Path $PSScriptRoot 'gta-temp-guard.ps1'
$ps = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
# SSH 세션에서는 USERDOMAIN 이 WORKGROUP 으로 나와 등록이 실패하므로 계정 이름은 토큰에서 읽는다.
$me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$a = New-ScheduledTaskAction -Execute "$env:WINDIR\System32\conhost.exe" -Argument "--headless $ps -NoProfile -ExecutionPolicy Bypass -File `"$script`""
$t = @(
    (New-ScheduledTaskTrigger -AtLogOn -User $me),
    (New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 5))
)
$p = New-ScheduledTaskPrincipal -UserId $me -LogonType Interactive -RunLevel Limited
$s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit 0 -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'GTA Temp Guard' -Action $a -Trigger $t -Principal $p -Settings $s -Force | Out-Null
# 옛 방식으로 돌던 것(본체가 작업에 바로 물린 것)을 내리고 지킴이로 다시 띄운다.
Stop-ScheduledTask -TaskName 'GTA Temp Guard' -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'gta-temp-guard\.ps1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-ScheduledTask -TaskName 'GTA Temp Guard'
'GTA Temp Guard 등록·시작'
