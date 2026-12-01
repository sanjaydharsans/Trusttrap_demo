$ErrorActionPreference = "Continue"
Write-Host "[05] Creating placeholder user accounts..."
foreach ($name in @("svc_backup","svc_monitor")) {
    $pwd = ConvertTo-SecureString "Placeholder2024!" -AsPlainText -Force
    Remove-LocalUser -Name $name -ErrorAction SilentlyContinue
    New-LocalUser -Name $name -Password $pwd -PasswordNeverExpires:$true -UserMayNotChangePassword:$true -Description "TrustTrap service account" -ErrorAction SilentlyContinue | Out-Null
    Add-LocalGroupMember -Group "Users" -Member $name -ErrorAction SilentlyContinue
    Write-Host "   Created: $name"
}
Write-Host "[05] Placeholder accounts created."
exit 0
