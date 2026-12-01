# V01 - CVE-2025-59287 | WSUS Deserialization RCE | CVSS 9.8 | CISA KEV
param([ValidateLength(20,20)][string]$Flag = "PLACEHOLDERFLAG00001")

$flagDir  = "C:\TrustTrap\flags"
New-Item -ItemType Directory -Force -Path $flagDir | Out-Null
$flagFile = "$flagDir\v01_flag.txt"

$content = @"
FLAG: $Flag
HINT: This flag was read as NT AUTHORITY\SYSTEM via WSUS port 8530.
NEXT: enumerate services for an unquoted service path to continue.
"@
$content | Out-File -FilePath $flagFile -Encoding utf8 -Force

$acl = New-Object System.Security.AccessControl.FileSecurity
$acl.SetAccessRuleProtection($true, $false)
$rule = New-Object System.Security.AccessControl.FileSystemAccessRule("NT AUTHORITY\SYSTEM","FullControl","None","None","Allow")
$acl.AddAccessRule($rule)
Set-Acl -Path $flagFile -AclObject $acl

Write-Host "[V01] WSUS CVE substrate ready. SYSTEM-only flag planted."
exit 0
