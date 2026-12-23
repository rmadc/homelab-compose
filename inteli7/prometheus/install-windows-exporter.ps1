# Installs windows_exporter on a Windows PC so Prometheus on INTELi7 can scrape
# its CPU, memory, disk, network and uptime. Run it as administrator on that PC:
#   pwsh install-windows-exporter.ps1
# The MSI is downloaded from the windows_exporter release and checked against
# the SHA-256 below. It installs the service `windows_exporter` on port 9182. The
# metrics page has no authentication, so a firewall rule lets only INTELi7
# reach it (Prometheus on INTELi7 runs in Docker, so it can arrive from 127.0.0.1). Running the script again reinstalls the service and the rule.
[CmdletBinding()]
param(
  [string[]]$AllowFrom = @('192.168.1.37', '127.0.0.1', '192.168.1.48', '192.168.1.52'),
  [int]$Port = 9182
)
$ErrorActionPreference = 'Stop'
$version = '0.32.2'
# From sha256sums.txt in the v0.32.2 release of prometheus-community/windows_exporter.
$sha256 = '03978be4ba62fcc3577e8c30e7dedc6f97fdae0dc2d65cd09aba5b1db8b26719'
$collectors = 'cpu,memory,logical_disk,net,os,system'
$ruleName = 'Nexus windows_exporter (INTELi7 only)'

$principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Run this script as administrator.' }

# Download into a new, empty folder and check it before installing.
$temp = Join-Path ([IO.Path]::GetTempPath()) ('wexp-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $temp | Out-Null
try {
  $msi = Join-Path $temp "windows_exporter-$version-amd64.msi"
  $url = "https://github.com/prometheus-community/windows_exporter/releases/download/v$version/windows_exporter-$version-amd64.msi"
  Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $msi
  $actual = (Get-FileHash -LiteralPath $msi -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actual -ne $sha256) { throw "Checksum mismatch for $url`: $actual" }
  $msiArgs = @('/i', "`"$msi`"", '/qn', "ENABLED_COLLECTORS=$collectors", "LISTEN_PORT=$Port")
  $p = Start-Process -FilePath msiexec.exe -ArgumentList $msiArgs -Wait -PassThru
  if ($p.ExitCode -ne 0) { throw "msiexec exit code $($p.ExitCode)" }
} finally {
  Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}

Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port -RemoteAddress $AllowFrom | Out-Null
Start-Service windows_exporter -ErrorAction SilentlyContinue
Write-Host "windows_exporter $version listens on port $Port, open only to $($AllowFrom -join ', ')."
