# V06 - Plaintext Credentials | MITRE T1552.001 / T1552.002
param([ValidateLength(20,20)][string]$Flag = "PLACEHOLDERFLAG00001")

$winlogonKey = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon"
Set-ItemProperty -Path $winlogonKey -Name "AutoAdminLogon"    -Value "1"          -Type String
Set-ItemProperty -Path $winlogonKey -Name "DefaultUserName"   -Value "svc_backup" -Type String
Set-ItemProperty -Path $winlogonKey -Name "DefaultPassword"   -Value $Flag        -Type String
Set-ItemProperty -Path $winlogonKey -Name "DefaultDomainName" -Value "TrustTrap"  -Type String

$webConfigPath = "C:\inetpub\wwwroot\app\web.config"
New-Item -ItemType Directory -Force -Path (Split-Path $webConfigPath) | Out-Null
@"
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <appSettings>
    <add key="DbServer"   value="localhost" />
    <add key="DbName"     value="AppDB" />
    <add key="DbUser"     value="sa" />
    <add key="DbPassword" value="$Flag" />
    <!-- HINT: Next - look for scheduled tasks or WMI subscriptions -->
  </appSettings>
</configuration>
"@ | Out-File $webConfigPath -Encoding utf8

Write-Host "[V06] Plaintext credentials planted in registry and web.config."
exit 0
