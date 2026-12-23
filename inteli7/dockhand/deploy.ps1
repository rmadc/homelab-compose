<#
Deploys one committed version of this folder to a copy outside any repository
and starts it there. Previews unless -Apply is given. Run it from a normal
terminal on INTELi7.

  pwsh inteli7/dockhand/deploy.ps1           preview
  pwsh inteli7/dockhand/deploy.ps1 -Apply    copy and start

The copy's DEPLOYED file holds the commit and the hash of every file, and
deploys.log keeps one line per run. A fresh install starts without
authentication: pass -BindAddress 127.0.0.1 until it is enabled.
#>
param(
    [switch]$Apply,
    [string]$BindAddress = '192.168.1.37',
    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'homelab\dockhand')
)
$ErrorActionPreference = 'Stop'
function Assert-Success($what) { if ($LASTEXITCODE) { throw "$what failed." } }

Set-Location $PSScriptRoot
if (git status --porcelain -- .) { throw 'This folder has uncommitted changes. Commit them first.' }
git fetch -q origin main; Assert-Success 'git fetch'
git merge-base --is-ancestor HEAD origin/main
if ($LASTEXITCODE) { throw 'HEAD is not part of origin/main. Deploy from main.' }
$commit = git rev-parse HEAD
$env:DOCKHAND_BIND_ADDRESS = $BindAddress

if (-not $Apply) {
    Write-Output "Preview of $commit for $Destination on $BindAddress."
    docker compose up -d --dry-run; Assert-Success 'docker compose'
    return
}

New-Item -ItemType Directory -Force $Destination | Out-Null
Get-ChildItem $Destination -Force | Where-Object Name -ne 'deploys.log' | Remove-Item -Recurse -Force

$tar = Join-Path ([IO.Path]::GetTempPath()) "dockhand-$commit.tar"
Set-Location (git rev-parse --show-toplevel)
git -c core.autocrlf=false archive --format=tar -o $tar "${commit}:inteli7/dockhand"; Assert-Success 'git archive'
tar -xf $tar -C $Destination; Assert-Success 'tar'
Remove-Item $tar

Set-Location $Destination
Set-Content .env "DOCKHAND_BIND_ADDRESS=$BindAddress"
$hashes = Get-ChildItem -File -Force | Sort-Object Name | ForEach-Object { '{0}  {1}' -f (Get-FileHash $_).Hash.ToLower(), $_.Name }
$stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
Set-Content DEPLOYED (@("commit $commit", "deployed $stamp") + $hashes)

docker compose up -d
$result = $LASTEXITCODE
Add-Content deploys.log "$stamp $commit bind=$BindAddress exit=$result"
if ($result) { throw 'docker compose failed.' }
