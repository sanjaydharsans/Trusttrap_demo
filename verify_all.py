#!/home/sanjay/winrm-env/bin/python3
"""
verify_all.py — Check all vulnerabilities are active
Usage: python3 verify_all.py [winrm_port]
Example: ~/winrm-env/bin/python3 verify_all.py 15985
"""
import sys
import winrm

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 15985

s = winrm.Session(
    f'http://127.0.0.1:{PORT}/wsman',
    auth=('Administrator', 'Packer1234!'),
    transport='basic',
    server_cert_validation='ignore',
    operation_timeout_sec=30,
    read_timeout_sec=35
)

checks = {
    "WinRM Connection":   'Write-Host (whoami)',
    "Build UBR < 4297":  r'=(Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").UBR; if([int] -lt 4297){Write-Host "PASS UBR="}else{Write-Host "FAIL UBR="}',
    "V01 WSUS Running":  r'=Get-Service WSUSService -EA SilentlyContinue; if(.Status -eq "Running"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V01 Flag File":     r'if(Test-Path "C:\TrustTrap\flags\v01_flag.txt"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V02 Unquoted Svc":  r'=Get-WmiObject Win32_Service|?{FILE 22: data/top500.txt created ✓.PathName -notlike "\"*" -and FILE 22: data/top500.txt created ✓.PathName -like "* *"}; if(){Write-Host "PASS "}else{Write-Host "FAIL"}',
    "V02 Flag":          r'if(Test-Path "C:\Program Files\Trusted\flag.txt"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V03 PATH Utils":    r'=[Environment]::GetEnvironmentVariable("Path","Machine"); if( -like "C:\Utils*"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V03 Flag":          r'if(Test-Path "C:\Utils\flag.txt"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V04 CER File":      r'if(Test-Path "C:\TrustTrap\certs\update.cer"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V05 PrintSpoofer":  r'if(Test-Path "C:\TrustTrap\tools\PrintSpoofer64.exe"){Write-Host "PASS"}else{Write-Host "FAIL - NOT STAGED"}',
    "V05 Flag File":     r'if(Test-Path "C:\TrustTrap\flags\v05_system_flag.txt"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V06 Registry":      r'=(Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon").DefaultPassword; if(.Length -gt 0){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V06 web.config":    r'if((Get-Content "C:\inetpub\wwwroot\app\web.config" -Raw) -match "DbPassword"){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V07 WMI Filter":    r'=Get-WMIObject -Namespace root\subscription -Class __EventFilter|?{FILE 22: data/top500.txt created ✓.Name -eq "TrustTrapFilter"}; if(){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V07 WMI Consumer":  r'=Get-WMIObject -Namespace root\subscription -Class CommandLineEventConsumer|?{FILE 22: data/top500.txt created ✓.Name -eq "TrustTrapConsumer"}; if(){Write-Host "PASS"}else{Write-Host "FAIL"}',
    "V08 User Exists":   r'=Get-LocalUser svc_monitor -EA SilentlyContinue; if(){Write-Host "PASS Enabled="}else{Write-Host "FAIL"}',
    "V08 WinRM Group":   r'=Get-LocalGroupMember "Remote Management Users" -EA SilentlyContinue|?{FILE 22: data/top500.txt created ✓.Name -like "*svc_monitor*"}; if(){Write-Host "PASS"}else{Write-Host "FAIL"}',
}

print(f"\n{'='*60}")
print(f" TrustTrap — Vulnerability Verification  (port {PORT})")
print(f"{'='*60}")
passed = failed = 0
for name, script in checks.items():
    try:
        r   = s.run_ps(script)
        out = r.std_out.decode('utf-8', errors='replace').strip()
        icon = "✅" if "PASS" in out else "❌" if "FAIL" in out else "ℹ️ "
        print(f"  {icon} {name:<26} {out}")
        passed += "PASS" in out
        failed += "FAIL" in out
    except Exception as e:
        print(f"  ❌ {name:<26} ERROR: {e}")
        failed += 1
print(f"{'='*60}")
print(f"  {passed} PASSED  |  {failed} FAILED")
print(f"{'='*60}")
print("\nNOTE: Only SELECTED vulnerabilities will show PASS.")
print("Cross-check with config_studentNN.json for selected vulns.\n")
