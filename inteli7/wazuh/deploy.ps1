<#
Deploys one committed version of this folder to a copy outside any repository
and starts it there. Previews unless -Apply is given. Run it from a normal
terminal on INTELi7.

  pwsh inteli7/wazuh/deploy.ps1           preview
  pwsh inteli7/wazuh/deploy.ps1 -Apply    copy and start

Passwords (.env, secrets\) and certificates live only in the copy and are kept
between deploys. -ImportFrom copies them once from an older folder.

The copy's DEPLOYED file holds the commit and the hash of every deployed file,
and deploys.log keeps one line per run.
#>
param(
    [switch]$Apply,
    [string]$ImportFrom,
    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'homelab\wazuh')
)
$ErrorActionPreference = 'Stop'
function Assert-Success($what) { if ($LASTEXITCODE) { throw "$what failed." } }
$kept = '.env', 'secrets', 'config\wazuh_indexer_ssl_certs'

if ($ImportFrom) { $ImportFrom = (Resolve-Path $ImportFrom).Path }
Set-Location $PSScriptRoot
if (git status --porcelain -- .) { throw 'This folder has uncommitted changes. Commit them first.' }
git fetch -q origin main; Assert-Success 'git fetch'
git merge-base --is-ancestor HEAD origin/main
if ($LASTEXITCODE) { throw 'HEAD is not part of origin/main. Deploy from main.' }
$commit = git rev-parse HEAD

if (-not $Apply) {
    $from = if (Test-Path (Join-Path $Destination '.env')) { $Destination } else { $ImportFrom }
    if (-not $from) { throw 'No .env yet. Preview with -ImportFrom, or see the README.' }
    Write-Output "Preview of $commit for $Destination."
    docker compose -f compose.yaml --project-directory $Destination --env-file (Join-Path $from '.env') up -d --dry-run
    Assert-Success 'docker compose'
    return
}

New-Item -ItemType Directory -Force (Join-Path $Destination 'config') | Out-Null
if ($ImportFrom) {
    foreach ($item in $kept) {
        $to = Join-Path $Destination $item
        if (Test-Path $to) { Write-Output "Kept the existing $item." }
        else { Copy-Item (Join-Path $ImportFrom $item) $to -Recurse }
    }
}

# Replace everything that comes from git; leave what only the copy holds.
$certs = Join-Path $Destination 'config\wazuh_indexer_ssl_certs'
Get-ChildItem $Destination -Force | Where-Object Name -notin '.env', 'secrets', 'config', 'deploys.log' | Remove-Item -Recurse -Force
Get-ChildItem (Join-Path $Destination 'config') -Force | Where-Object FullName -ne $certs | Remove-Item -Recurse -Force

$tar = Join-Path ([IO.Path]::GetTempPath()) "wazuh-$commit.tar"
$top = git rev-parse --show-toplevel
git -C $top -c core.autocrlf=false archive --format=tar -o $tar "${commit}:inteli7/wazuh"; Assert-Success 'git archive'
$files = git -C $top ls-tree -r --name-only "${commit}:inteli7/wazuh"
tar -xf $tar -C $Destination; Assert-Success 'tar'
Remove-Item $tar

Set-Location $Destination
$hashes = $files | ForEach-Object { '{0}  {1}' -f (Get-FileHash $_).Hash.ToLower(), $_ }
$stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
Set-Content DEPLOYED (@("commit $commit", "deployed $stamp") + $hashes)

# Docker creates an empty folder for a missing bind mount source, so check first.
$needed = '.env', 'secrets\internal_users.yml', 'secrets\wazuh.yml', 'config\wazuh_indexer_ssl_certs\root-ca.pem'
$missing = $needed | Where-Object { -not (Test-Path $_ -PathType Leaf) }
if ($missing) { throw "Files copied, stack not started. Missing: $($missing -join ', '). See 'Fresh install' in the README." }

docker compose up -d
$result = $LASTEXITCODE
Add-Content deploys.log "$stamp $commit exit=$result"
if ($result) { throw 'docker compose failed.' }
