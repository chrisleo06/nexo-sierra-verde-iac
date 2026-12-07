# Bootstrap idempotente de red (10.10.30.10), WinRM HTTPS y DNS para Windows Server 2025
$ErrorActionPreference = "Stop"

# 1. Asignar IP fija 10.10.30.10/16 al segundo adaptador (Host-Only) si aún no la tiene
$existingIp = Get-NetIPAddress -IPAddress "10.10.30.10" -ErrorAction SilentlyContinue
if (-not $existingIp) {
    $adapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" } | Sort-Object ifIndex
    if ($adapters.Count -ge 2) {
        $hostOnly = $adapters[1]
        New-NetIPAddress -InterfaceIndex $hostOnly.ifIndex -IPAddress "10.10.30.10" -PrefixLength 16 -ErrorAction SilentlyContinue | Out-Null
        Set-DnsClientServerAddress -InterfaceIndex $hostOnly.ifIndex -ServerAddresses ("10.10.10.10", "8.8.8.8")
    }
}

# 2. Habilitar WinRM y configurar escucha HTTPS (puerto 5986) con certificado autofirmado
Set-NetConnectionProfile -NetworkCategory Private -ErrorAction SilentlyContinue
winrm quickconfig -quiet
Set-Item -Path WSMan:\localhost\Service\Auth\Basic -Value $true
Set-Item -Path WSMan:\localhost\Service\AllowUnencrypted -Value $false

$cert = Get-ChildItem -Path Cert:\LocalMachine\My | Where-Object { $_.Subject -eq "CN=cor-win01.sierraverde.test" } | Select-Object -First 1
if (-not $cert) {
    $cert = New-SelfSignedCertificate -DnsName "cor-win01.sierraverde.test", "10.10.30.10" -CertStoreLocation "Cert:\LocalMachine\My"
}

$httpsListener = Get-ChildItem WSMan:\localhost\Listener | Where-Object { $_.Keys -contains "Transport=HTTPS" }
if (-not $httpsListener) {
    New-Item -Path WSMan:\localhost\Listener -Transport HTTPS -Address * -CertificateThumbPrint $cert.Thumbprint -Force
}

# 3. Abrir puerto 5986 en el Firewall de Windows
if (-not (Get-NetFirewallRule -Name "Ansible-WinRM-HTTPS" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name "Ansible-WinRM-HTTPS" -DisplayName "WinRM HTTPS (Ansible)" -Enabled True -Direction Inbound -Protocol TCP -LocalPort 5986 -Action Allow
}
