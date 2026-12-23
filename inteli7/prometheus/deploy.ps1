<#
Deploys one committed version of this folder to a copy outside any repository
and starts it there. Previews unless -Apply is given. Run it from a normal
terminal on INTELi7.

  pwsh inteli7/prometheus/deploy.ps1           preview
  pwsh inteli7/prometheus/deploy.ps1 -Apply    copy and start

The copy's DEPLOYED file holds the commit and the hash of every file, and
deploys.log keeps one line per run. The container is recreated on every run, so
a changed prometheus.yml is read.

The history lives in the volume prometheus-lab_data. When that volume does not
exist but a container has its history in another one, -Apply stops it, copies
the history across and leaves the old volume where it is.
#>
param(
    [switch]$Apply,
    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'homelab\prometheus')
)
$ErrorActionPreference = 'Stop'
function Assert-Success($what) { if ($LASTEXITCODE) { throw "$what failed." } }

$container = 'prometheus-lab-prometheus-1'
$volume = 'prometheus-lab_data'
$image = 'prom/prometheus:v3.16.0'

Set-Location $PSScriptRoot
if (git status --porcelain -- .) { throw 'This folder has uncommitted changes. Commit them first.' }
git fetch -q origin main; Assert-Success 'git fetch'
git merge-base --is-ancestor HEAD origin/main
if ($LASTEXITCODE) { throw 'HEAD is not part of origin/main. Deploy from main.' }
$commit = git rev-parse HEAD

docker run --rm -v "${PSScriptRoot}:/check:ro" --entrypoint promtool $image check config /check/prometheus.yml
Assert-Success 'promtool'

$old = $null
if ((docker volume ls -q) -notcontains $volume) {
    if (docker ps -aq --filter "name=^$container$") {
        $old = docker inspect $container --format '{{range .Mounts}}{{if eq .Destination "/prometheus"}}{{.Name}}{{end}}{{end}}'
    }
}

if (-not $Apply) {
    Write-Output "Preview of $commit for $Destination."
    if ($old) { Write-Output "The history in volume $old would be copied to $volume." }
    docker compose up -d --force-recreate --dry-run; Assert-Success 'docker compose'
    return
}

New-Item -ItemType Directory -Force $Destination | Out-Null
Get-ChildItem $Destination -Force | Where-Object Name -ne 'deploys.log' | Remove-Item -Recurse -Force

$tar = Join-Path ([IO.Path]::GetTempPath()) "prometheus-$commit.tar"
Set-Location (git rev-parse --show-toplevel)
git -c core.autocrlf=false archive --format=tar -o $tar "${commit}:inteli7/prometheus"; Assert-Success 'git archive'
tar -xf $tar -C $Destination; Assert-Success 'tar'
Remove-Item $tar

Set-Location $Destination
$hashes = Get-ChildItem -File -Force | Sort-Object Name | ForEach-Object { '{0}  {1}' -f (Get-FileHash $_).Hash.ToLower(), $_.Name }
$stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
Set-Content DEPLOYED (@("commit $commit", "deployed $stamp") + $hashes)

if ($old) {
    docker stop $container | Out-Null; Assert-Success 'docker stop'
    docker volume create --label com.docker.compose.project=prometheus-lab --label com.docker.compose.volume=data $volume | Out-Null
    Assert-Success 'docker volume create'
    docker run --rm --user root --entrypoint sh -v "${old}:/from:ro" -v "${volume}:/to" $image -c 'cp -a /from/. /to/ && diff -r /from /to'
    if ($LASTEXITCODE) {
        docker volume rm $volume | Out-Null
        docker start $container | Out-Null
        throw 'Copying the history failed. The old container was started again.'
    }
}

docker compose up -d --force-recreate
$result = $LASTEXITCODE
Add-Content deploys.log "$stamp $commit exit=$result"
if ($result) { throw 'docker compose failed.' }
