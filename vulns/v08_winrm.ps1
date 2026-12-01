# V08 - Weak WinRM Password | MITRE T1078 / T1021.006
# Only sets the weak password + group membership. WinRM service access is
# granted once in the base build (01_base_setup.ps1 RootSDDL grant), so this
# script never touches WinRM and cannot drop the injecting session.
param(
    [ValidateLength(1,20)][string]$Flag = "Winter2026!",
    [string]$Username = "svc_monitor"
)

$secPwd = ConvertTo-SecureString $Flag -AsPlainText -Force
if (Get-LocalUser -Name $Username -ErrorAction SilentlyContinue) {
    Set-LocalUser -Name $Username -Password $secPwd
    Enable-LocalUser -Name $Username
} else {
    New-LocalUser -Name $Username -Password $secPwd -FullName "Monitor Service Account" -Description "System monitoring - HINT: try common passwords on WinRM port 5985" -PasswordNeverExpires:$true -UserMayNotChangePassword:$true | Out-Null
}

Add-LocalGroupMember -Group "Users"                   -Member $Username -ErrorAction SilentlyContinue
Add-LocalGroupMember -Group "Remote Management Users" -Member $Username -ErrorAction SilentlyContinue

Write-Host "[V08] Weak WinRM account '$Username' ready."
exit 0
