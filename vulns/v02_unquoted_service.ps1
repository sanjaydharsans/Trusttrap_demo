# V02 - Unquoted Service Path | MITRE T1574.009
param([ValidateLength(20,20)][string]$Flag = "PLACEHOLDERFLAG00001")

$serviceDir  = "C:\Program Files\Trusted Service"
$writableDir = "C:\Program Files\Trusted"
New-Item -ItemType Directory -Force -Path $serviceDir  | Out-Null
New-Item -ItemType Directory -Force -Path $writableDir | Out-Null
Copy-Item "C:\Windows\System32\timeout.exe" "$serviceDir\monitor.exe" -Force -ErrorAction SilentlyContinue

sc.exe create TrustedMonitor binPath= "C:\Program Files\Trusted Service\monitor.exe" DisplayName= "Trusted Monitor Service" start= auto | Out-Null

$acl  = Get-Acl $writableDir
$rule = New-Object System.Security.AccessControl.FileSystemAccessRule("BUILTIN\Users","Modify,ReadAndExecute,ListDirectory,Read,Write","ContainerInherit,ObjectInherit","None","Allow")
$acl.AddAccessRule($rule)
Set-Acl -Path $writableDir -AclObject $acl

"FLAG: $Flag`r`nHINT: Enumerate services with unquoted paths. Next: check whoami /priv for SeImpersonatePrivilege." | Out-File "$writableDir\flag.txt" -Encoding utf8
Write-Host "[V02] Unquoted service path planted."
exit 0
