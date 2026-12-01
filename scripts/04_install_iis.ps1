$ErrorActionPreference = 'Continue'
Write-Host "[04] Installing IIS..."
Install-WindowsFeature -Name Web-Server, Web-Common-Http, Web-Static-Content `
    -IncludeManagementTools -Restart:$false | Out-Null
Start-Service -Name 'W3SVC' -ErrorAction SilentlyContinue
Set-Service   -Name 'W3SVC' -StartupType Automatic -ErrorAction SilentlyContinue
$appDir = 'C:\inetpub\wwwroot\app'
New-Item -ItemType Directory -Force -Path $appDir | Out-Null
@'
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <appSettings>
    <add key="DbServer"   value="localhost" />
    <add key="DbName"     value="AppDB" />
    <add key="DbUser"     value="sa" />
    <add key="DbPassword" value="PLACEHOLDER" />
  </appSettings>
</configuration>
'@ | Out-File "$appDir\web.config" -Encoding utf8
Write-Host "[04] IIS installed."
exit 0
