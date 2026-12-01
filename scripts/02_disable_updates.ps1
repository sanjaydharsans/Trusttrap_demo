$ErrorActionPreference = "Continue"
Write-Host "[02] Disabling Windows Update..."

foreach ($svc in @("wuauserv","UsoSvc")) {
    Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
    Set-Service  -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
    Write-Host "   Disabled: $svc"
}

$auKey = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
New-Item -Path $auKey -Force | Out-Null
Set-ItemProperty -Path $auKey -Name "NoAutoUpdate" -Value 1 -Type DWord
Set-ItemProperty -Path $auKey -Name "AUOptions"    -Value 1 -Type DWord

$ubr = try { (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion" -ErrorAction Stop).UBR } catch { 0 }
Write-Host "   Current UBR: $ubr"
if ([int]$ubr -ge 4297) {
    Write-Host "   WARNING: Build UBR $ubr is 4297 or higher - WSUS CVE may be patched."
} else {
    Write-Host "   UBR $ubr below patch threshold."
}

Write-Host "[02] Updates disabled."
exit 0
