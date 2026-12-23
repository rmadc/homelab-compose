# Replaces the default Wazuh passwords with random ones and restarts the stack.
# New passwords are written to .env next to this script, which Git ignores.
# Running it again keeps the passwords in .env and applies them again.
$ErrorActionPreference = 'Stop'

$envFile = Join-Path $PSScriptRoot '.env'
$secrets = Join-Path $PSScriptRoot 'secrets'
$compose = 'compose', '-f', "$PSScriptRoot\compose.yaml"
$indexer = 'wazuh-wazuh.indexer-1'
$tools = '/usr/share/wazuh-indexer/plugins/opensearch-security/tools'
$certs = '/usr/share/wazuh-indexer/config/certs'
$javaHome = 'JAVA_HOME=/usr/share/wazuh-indexer/jdk'

function Invoke-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw "docker failed with exit code $LASTEXITCODE" }
}

# The Wazuh API wants upper case, lower case, a digit and a symbol.
function New-Password {
    $sets = 'ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnpqrstuvwxyz', '23456789', '.-_'
    $all = -join $sets
    $chars = @($sets | ForEach-Object { $_[(Get-Random -Maximum $_.Length)] })
    $chars += 1..20 | ForEach-Object { $all[(Get-Random -Maximum $all.Length)] }
    # Start with a letter so no tool reads the password as an option.
    'W' + (-join ($chars | Get-Random -Count $chars.Count))
}

if (-not (Test-Path $envFile)) {
    @(
        "WAZUH_ADMIN_PASSWORD=$(New-Password)"
        "WAZUH_DASHBOARD_PASSWORD=$(New-Password)"
        "WAZUH_API_PASSWORD=$(New-Password)"
    ) | Set-Content $envFile
}
$pw = @{}
Get-Content $envFile | ForEach-Object { $name, $value = $_ -split '=', 2; $pw[$name] = $value }

# Hash inside the indexer. The password travels as an environment variable, so
# it does not appear in a command line.
function Get-Hash($password) {
    $env:WZ_PASSWORD = $password
    try {
        $out = Invoke-Docker exec -e WZ_PASSWORD -e $javaHome $indexer bash "$tools/hash.sh" -env WZ_PASSWORD
    }
    finally { Remove-Item Env:WZ_PASSWORD }
    $hash = $out | Where-Object { $_ -like '$2*' } | Select-Object -Last 1
    if (-not $hash) { throw 'hash.sh returned no hash' }
    $hash
}

New-Item -ItemType Directory -Force $secrets | Out-Null

# Only the two users the stack needs. The upstream file also has demo users with
# known passwords.
@"
---
_meta:
  type: "internalusers"
  config_version: 2

admin:
  hash: "$(Get-Hash $pw.WAZUH_ADMIN_PASSWORD)"
  reserved: true
  backend_roles:
  - "admin"

kibanaserver:
  hash: "$(Get-Hash $pw.WAZUH_DASHBOARD_PASSWORD)"
  reserved: true
"@ | Set-Content "$secrets\internal_users.yml"

@"
hosts:
  - 1513629884013:
      url: "https://wazuh.manager"
      port: 55000
      username: wazuh-wui
      password: "$($pw.WAZUH_API_PASSWORD)"
      run_as: true
"@ | Set-Content "$secrets\wazuh.yml"

Write-Host 'Restarting Wazuh with the new passwords...'
Invoke-Docker @compose down
Invoke-Docker @compose up -d

# The indexer keeps users in its own index, so load the new file into it.
Write-Host 'Waiting for the indexer...'
$applied = $false
foreach ($try in 1..30) {
    Start-Sleep 10
    & docker exec -e $javaHome $indexer bash "$tools/securityadmin.sh" `
        -f /usr/share/wazuh-indexer/config/opensearch-security/internal_users.yml -t internalusers `
        -icl -nhnv -p 9200 -cacert "$certs/root-ca.pem" -cert "$certs/admin.pem" -key "$certs/admin-key.pem"
    if ($LASTEXITCODE -eq 0) { $applied = $true; break }
}
if (-not $applied) { throw 'The indexer did not accept the new users after 5 minutes.' }

Write-Host "Done. Your passwords are in $envFile"
