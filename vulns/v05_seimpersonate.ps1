# V05 - SeImpersonate + PrintSpoofer -> SYSTEM | MITRE T1134.001
param([ValidateLength(20,20)][string]$Flag = "PLACEHOLDERFLAG00001")

if (-not (Test-Path "C:\TrustTrap\tools\PrintSpoofer64.exe")) {
    Write-Warning "PrintSpoofer64.exe not staged - continuing without it."
}

$secCfg = "C:\TrustTrap\secedit_export.cfg"
$secDb  = "C:\TrustTrap\secedit.sdb"
secedit /export /cfg $secCfg /quiet | Out-Null
$cfg    = Get-Content $secCfg
$newCfg = $cfg | ForEach-Object {
    if ($_ -match "SeImpersonatePrivilege\s*=") { "$_ ,*S-1-5-32-545" }
    else { $_ }
}
if (-not ($newCfg -match "SeImpersonatePrivilege")) {
    $newCfg = $newCfg -replace "\[Privilege Rights\]", "[Privilege Rights]`nSeImpersonatePrivilege = *S-1-5-32-545"
}
$newCfg | Out-File $secCfg -Encoding unicode
secedit /configure /db $secDb /cfg $secCfg /quiet | Out-Null
Remove-Item $secCfg, $secDb -Force -ErrorAction SilentlyContinue

$flagFile = "C:\TrustTrap\flags\v05_system_flag.txt"
New-Item -ItemType Directory -Force -Path "C:\TrustTrap\flags" | Out-Null
"FLAG: $Flag`r`nHINT: You are SYSTEM. Next: query the registry for stored credentials (Winlogon key)." | Out-File $flagFile -Encoding utf8

$acl = New-Object System.Security.AccessControl.FileSecurity
$acl.SetAccessRuleProtection($true, $false)
$rule = New-Object System.Security.AccessControl.FileSystemAccessRule("NT AUTHORITY\SYSTEM","FullControl","None","None","Allow")
$acl.AddAccessRule($rule)
Set-Acl -Path $flagFile -AclObject $acl

Write-Host "[V05] SeImpersonate configured. SYSTEM flag planted."
exit 0
