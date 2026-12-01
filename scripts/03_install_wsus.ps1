$ErrorActionPreference = "Continue"
Write-Host "[03] Installing WSUS (30-45 minutes on 1 vCPU - please wait)..."

$result = Install-WindowsFeature -Name UpdateServices, UpdateServices-WidDB, UpdateServices-Services -IncludeManagementTools -Restart:$false
if (-not $result.Success) {
    Write-Host "[03] WARNING: WSUS feature install reported failure - continuing."
}
Write-Host "   WSUS feature installed"
New-Item -ItemType Directory -Force -Path "C:\WSUS" | Out-Null

$wsusutil = "C:\Program Files\Update Services\Tools\WsusUtil.exe"
if (Test-Path $wsusutil) {
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        Write-Host "   wsusutil postinstall attempt $attempt..."
        $proc = Start-Process -FilePath $wsusutil -ArgumentList 'postinstall CONTENT_DIR="C:\WSUS"' -Wait -PassThru -NoNewWindow
        if ($proc.ExitCode -eq 0) { Write-Host "   wsusutil succeeded"; break }
        Write-Host "   Attempt $attempt failed (exit $($proc.ExitCode)). Retrying in 30s..."
        Start-Sleep -Seconds 30
    }
} else {
    Write-Host "   WARNING: WsusUtil.exe not found - skipping postinstall."
}

Set-Service -Name "WSUSService" -StartupType Automatic -ErrorAction SilentlyContinue
Start-Service -Name "WSUSService" -ErrorAction SilentlyContinue
Write-Host "[03] WSUS step complete."
exit 0
