<#
Deploys one committed version of this folder to a copy outside any repository
and registers the task that runs it after every wake. Previews unless -Apply is
given. Run it from a normal terminal on INTELi7.

  pwsh inteli7/docker-wake/deploy.ps1           preview
  pwsh inteli7/docker-wake/deploy.ps1 -Apply    copy and register

The copy's DEPLOYED file holds the commit and the hash of every file, and
deploys.log keeps one line per run. wake.log and its transcript are kept.
#>
param(
    [switch]$Apply,
    [string]$Destination = (Join-Path $env:LOCALAPPDATA 'homelab\docker-wake')
)
$ErrorActionPreference = 'Stop'
function Assert-Success($what) { if ($LASTEXITCODE) { throw "$what failed." } }
$task = 'homelab-docker-wake'

Set-Location $PSScriptRoot
if (git status --porcelain -- .) { throw 'This folder has uncommitted changes. Commit them first.' }
git fetch -q origin main; Assert-Success 'git fetch'
git merge-base --is-ancestor HEAD origin/main
if ($LASTEXITCODE) { throw 'HEAD is not part of origin/main. Deploy from main.' }
$commit = git rev-parse HEAD

if (-not $Apply) {
    Write-Output "Preview of $commit for $Destination, task $task."
    return
}

Write-Output "Copying $commit to $Destination"
New-Item -ItemType Directory -Force $Destination | Out-Null
Get-ChildItem $Destination -Force | Where-Object Name -notin 'deploys.log', 'wake.log', 'wake.transcript.txt' | Remove-Item -Recurse -Force

$tar = Join-Path ([IO.Path]::GetTempPath()) "docker-wake-$commit.tar"
Set-Location (git rev-parse --show-toplevel)
git -c core.autocrlf=false archive --format=tar -o $tar "${commit}:inteli7/docker-wake"; Assert-Success 'git archive'
tar -xf $tar -C $Destination; Assert-Success 'tar'
Remove-Item $tar

Set-Location $Destination
$hashes = Get-ChildItem -File -Force | Where-Object Name -notin 'deploys.log', 'wake.log', 'wake.transcript.txt' |
    Sort-Object Name | ForEach-Object { '{0}  {1}' -f (Get-FileHash $_).Hash.ToLower(), $_.Name }
$stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
Set-Content DEPLOYED (@("commit $commit", "deployed $stamp") + $hashes)

Write-Output "Registering the task $task"
$trigger = New-CimInstance -ClientOnly -CimClass (
    Get-CimClass MSFT_TaskEventTrigger -Namespace Root/Microsoft/Windows/TaskScheduler)
$trigger.Enabled = $true
$trigger.Delay = 'PT1M'
$trigger.Subscription = '<QueryList><Query Id="0" Path="System"><Select Path="System">' +
    "*[System[Provider[@Name='Microsoft-Windows-Power-Troubleshooter'] and EventID=1]]" +
    '</Select></Query></QueryList>'
# Task Scheduler does not find a Store-installed pwsh by name (0x80070002). The
# alias path stays the same across updates; the package folder does not.
$pwsh = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe'
if (-not (Test-Path $pwsh)) { $pwsh = Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe' }
if (-not (Test-Path $pwsh)) { throw 'pwsh.exe not found. Install PowerShell 7.' }
$action = New-ScheduledTaskAction -Execute $pwsh `
    -Argument "-NoProfile -NonInteractive -WindowStyle Hidden -File `"$(Join-Path $Destination 'wake.ps1')`""
# Docker Desktop belongs to the signed-in session, so the task runs there.
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 20) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $task -Trigger $trigger -Action $action -Principal $principal `
    -Settings $settings -Force | Out-Null

Add-Content deploys.log "$stamp $commit"
Write-Output "Done. Results go to $(Join-Path $Destination 'wake.log')"
