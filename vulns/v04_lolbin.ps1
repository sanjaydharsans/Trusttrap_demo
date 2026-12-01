# V04 - LOLBin Abuse (certutil) | MITRE T1218
param([ValidateLength(20,20)][string]$Flag = "PLACEHOLDERFLAG00001")

$certsDir = "C:\TrustTrap\certs"
New-Item -ItemType Directory -Force -Path $certsDir | Out-Null

$flagContent = "FLAG: $Flag`r`nHINT: Decoded with certutil. Next: check your privileges with whoami /priv"
$base64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($flagContent))
$lines = @("-----BEGIN CERTIFICATE-----")
for ($i = 0; $i -lt $base64.Length; $i += 64) {
    $lines += $base64.Substring($i, [Math]::Min(64, $base64.Length - $i))
}
$lines += "-----END CERTIFICATE-----"
$lines -join "`r`n" | Out-File "$certsDir\update.cer" -Encoding ascii

"Look in C:\TrustTrap\certs\ - decode with: certutil -decode update.cer output.txt" | Out-File "$certsDir\README.txt" -Encoding utf8
Write-Host "[V04] LOLBin certutil challenge planted."
exit 0
