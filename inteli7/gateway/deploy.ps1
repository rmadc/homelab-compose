<#
Deploys one committed version of this folder to a copy outside any repository
and starts it there. Previews unless -Apply is given. Run it from a normal
terminal on INTELi7.

  pwsh inteli7/gateway/deploy.ps1           preview
  pwsh inteli7/gateway/deploy.ps1 -Apply    copy and start

The copy's DEPLOYED file holds the commit and the hash of every file, and
deploys.log keeps one line per run.
#>
param(
    [switch]$Apply,
    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'homelab\gateway')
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

Write-Output "Copying $commit to $Destination"
New-Item -ItemType Directory -Force $Destination | Out-Null
Get-ChildItem $Destination -Force | Where-Object Name -ne 'deploys.log' | Remove-Item -Recurse -Force

$tar = Join-Path ([IO.Path]::GetTempPath()) "gateway-$commit.tar"
Set-Location (git rev-parse --show-toplevel)
git -c core.autocrlf=false archive --format=tar -o $tar "${commit}:inteli7/gateway"; Assert-Success 'git archive'
tar -xf $tar -C $Destination; Assert-Success 'tar'
Remove-Item $tar

Set-Location $Destination
$hashes = Get-ChildItem -File -Force -Recurse | Where-Object Name -ne 'deploys.log' | Sort-Object FullName | ForEach-Object {
    '{0}  {1}' -f (Get-FileHash $_).Hash.ToLower(), [IO.Path]::GetRelativePath($Destination, $_.FullName)
}
$stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
Set-Content DEPLOYED (@("commit $commit", "deployed $stamp") + $hashes)

Write-Output 'Starting the container.'
# Recreated, because the folder it mounts from is new.
docker compose up -d --force-recreate
$result = $LASTEXITCODE
Add-Content deploys.log "$stamp $commit exit=$result"
if ($result) { throw 'docker compose failed.' }
Write-Output 'Done.'
