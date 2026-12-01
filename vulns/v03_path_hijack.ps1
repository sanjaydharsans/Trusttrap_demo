# V03 - PATH Binary Planting | MITRE T1574.007
param([ValidateLength(20,20)][string]$Flag = "PLACEHOLDERFLAG00001")

$utilsDir = "C:\Utils"
New-Item -ItemType Directory -Force -Path $utilsDir | Out-Null

$acl  = Get-Acl $utilsDir
$rule = New-Object System.Security.AccessControl.FileSystemAccessRule("BUILTIN\Users","Modify,ReadAndExecute,ListDirectory,Read,Write","ContainerInherit,ObjectInherit","None","Allow")
$acl.AddAccessRule($rule)
Set-Acl -Path $utilsDir -AclObject $acl

$currentPath = [Environment]::GetEnvironmentVariable("Path","Machine")
if ($currentPath -notlike "*$utilsDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$utilsDir;$currentPath", "Machine")
}

"FLAG: $Flag`r`nHINT: This folder is writable and first in PATH. Next: use certutil to decode files in C:\TrustTrap\certs\" | Out-File "$utilsDir\flag.txt" -Encoding utf8
Write-Host "[V03] PATH hijack planted."
exit 0
