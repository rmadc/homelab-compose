<#
Deploys one committed version of this folder to a copy outside any repository
and starts it there. Previews unless -Apply is given. Run it from a normal
terminal on INTELi7.

  pwsh inteli7/semaphore/deploy.ps1           preview
  pwsh inteli7/semaphore/deploy.ps1 -Apply    copy and start

The first -Apply asks for a new admin password and makes the encryption key.
Each -Apply also reads the Keycloak client secret from Vault (log in first:
vault login -method=oidc). All stay in ~/.config/semaphore-secrets.

The copy's DEPLOYED file holds the commit and the hash of every file, and
deploys.log keeps one line per run.
#>
param(
    [switch]$Apply,
    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'homelab\semaphore')
)
$ErrorActionPreference = 'Stop'
function Assert-Success($what) { if ($LASTEXITCODE) { throw "$what failed." } }

Set-Location $PSScriptRoot
if (git status --porcelain -- .) { throw 'This folder has uncommitted changes. Commit them first.' }
git fetch -q origin main; Assert-Success 'git fetch'
git merge-base --is-ancestor HEAD origin/main
if ($LASTEXITCODE) { throw 'HEAD is not part of origin/main. Deploy from main.' }
$commit = git rev-parse HEAD

if (-not $Apply) {
    Write-Output "Preview of $commit for $Destination."
    docker compose config --quiet; Assert-Success 'docker compose'
    return
}

$secrets = Join-Path $env:USERPROFILE '.config\semaphore-secrets'
New-Item -ItemType Directory -Force $secrets | Out-Null
$passwordFile = Join-Path $secrets 'admin_password'
if (-not (Test-Path $passwordFile)) {
    $password = Read-Host 'New Semaphore admin password' -MaskInput
    if (-not $password) { throw 'No password given.' }
    Set-Content $passwordFile $password -NoNewline
}
$keyFile = Join-Path $secrets 'access_key'
if (-not (Test-Path $keyFile)) {
    $bytes = [Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
    Set-Content $keyFile ([Convert]::ToBase64String($bytes)) -NoNewline
}

# Read each time, so that a new secret reaches Semaphore. Vault being down does
# not stop a deploy that already has one.
$oidcFile = Join-Path $secrets 'oidc_client_secret'
$env:VAULT_ADDR = 'https://vault.ra.mad'
$oidc = vault kv get -mount=secret -field=client-secret apps/semaphore/oidc-client
if (-not $LASTEXITCODE) { Set-Content $oidcFile $oidc -NoNewline }
elseif (Test-Path $oidcFile) { Write-Warning 'Vault did not answer. Keeping the stored Keycloak secret.' }
else { throw 'No Keycloak secret. Apply homelab-terraform keycloak/, then: vault login -method=oidc' }

Write-Output "Copying $commit to $Destination"
New-Item -ItemType Directory -Force $Destination | Out-Null
Get-ChildItem $Destination -Force | Where-Object Name -ne 'deploys.log' | Remove-Item -Recurse -Force

$tar = Join-Path ([IO.Path]::GetTempPath()) "semaphore-$commit.tar"
Set-Location (git rev-parse --show-toplevel)
git -c core.autocrlf=false archive --format=tar -o $tar "${commit}:inteli7/semaphore"; Assert-Success 'git archive'
tar -xf $tar -C $Destination; Assert-Success 'tar'
Remove-Item $tar

Set-Location $Destination
$hashes = Get-ChildItem -File -Force | Sort-Object Name | ForEach-Object { '{0}  {1}' -f (Get-FileHash $_).Hash.ToLower(), $_.Name }
$stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
Set-Content DEPLOYED (@("commit $commit", "deployed $stamp") + $hashes)

Write-Output 'Starting the container. The first time, it downloads about 1.5 GB.'
# Recreated, because the folder it mounts from is new.
docker compose up -d --force-recreate
$result = $LASTEXITCODE
Add-Content deploys.log "$stamp $commit exit=$result"
if ($result) { throw 'docker compose failed.' }
Write-Output 'Done: https://semaphore.ra.mad, once inteli7/gateway runs (give it half a minute)'
