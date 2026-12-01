$ErrorActionPreference = "Continue"
Write-Host "[01] Base setup starting..."

foreach ($dir in @("C:\TrustTrap","C:\TrustTrap\vulns","C:\TrustTrap\tools","C:\TrustTrap\flags","C:\TrustTrap\logs","C:\TrustTrap\certs","C:\Temp")) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

$rules = @(
    @{Name="WinRM HTTP"; Port=5985},
    @{Name="SMB";        Port=445},
    @{Name="WSUS HTTP";  Port=8530},
    @{Name="HTTP IIS";   Port=80}
)
foreach ($r in $rules) {
    New-NetFirewallRule -DisplayName $r.Name -Direction Inbound -Action Allow -Protocol TCP -LocalPort $r.Port -ErrorAction SilentlyContinue | Out-Null
    Write-Host "   Firewall: $($r.Name) port $($r.Port)"
}

# Local accounts get full tokens over the network
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "LocalAccountTokenFilterPolicy" -Value 1 -Type DWord

# PERMANENT FIX: grant Remote Management Users (S-1-5-32-580) access at the WinRM
# SERVICE level (RootSDDL). This is the layer that controls who can connect at all.
# Applies live, NO service restart (so it never drops the Packer/injection session).
# Any account later added to Remote Management Users (e.g. svc_monitor in V08) can then log in.
try {
    $sid = 'S-1-5-32-580'
    $cur = (Get-Item WSMan:\localhost\Service\RootSDDL).Value
    if ($cur -notmatch $sid) {
        $new = $cur -replace '\(A;', "(A;;GA;;;$sid)(A;"
        Set-Item WSMan:\localhost\Service\RootSDDL -Value $new -Force
        Write-Host "   Granted Remote Management Users WinRM service access (RootSDDL)."
    } else {
        Write-Host "   RootSDDL already grants Remote Management Users."
    }
} catch { Write-Host "   RootSDDL grant note: $_" }

Write-Host "[01] Base setup complete."
exit 0
