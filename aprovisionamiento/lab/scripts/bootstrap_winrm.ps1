# Bootstrap idempotente de WinRM HTTPS y red para Windows Server 2025
$ErrorActionPreference = "Stop"

# 1. Habilitar WinRM y configurar escucha HTTPS (puerto 5986) con certificado autofirmado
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

# 2. Abrir puerto 5986 en el Firewall de Windows
if (-not (Get-NetFirewallRule -Name "Ansible-WinRM-HTTPS" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name "Ansible-WinRM-HTTPS" -DisplayName "WinRM HTTPS (Ansible)" -Enabled True -Direction Inbound -Protocol TCP -LocalPort 5986 -Action Allow
}

# 3. Configurar DNS primario hacia Xalapa (10.10.10.10) en la interfaz privada
$adapter = Get-NetIPAddress -IPAddress "10.10.30.10" -ErrorAction SilentlyContinue
if ($adapter) {
    Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -ServerAddresses ("10.10.10.10", "8.8.8.8")
}
