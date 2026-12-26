<#
Runs after the PC wakes. Sleep can leave the WSL network stuck: containers keep
running, but nothing can create a network. This tries to create one, and only if
that fails restarts WSL and Docker Desktop. Every run adds a line to wake.log.

  pwsh wake.ps1 -CheckOnly    test and log, change nothing
#>
param(
    [switch]$CheckOnly,
    [string]$Log = (Join-Path $PSScriptRoot 'wake.log')
)
$ErrorActionPreference = 'Stop'
$probe = 'wake-check'

# Runs a command with a time limit. A stuck network never answers.
function Invoke-Limited([string]$File, [string[]]$Arguments, [int]$Seconds) {
    $out = New-TemporaryFile
    $err = New-TemporaryFile
    try {
        $process = Start-Process $File $Arguments -PassThru -WindowStyle Hidden `
            -RedirectStandardOutput $out -RedirectStandardError $err
        if (-not $process.WaitForExit($Seconds * 1000)) {
            $process.Kill($true)
            return [pscustomobject]@{ Ok = $false; TimedOut = $true; Output = @() }
        }
        $process.WaitForExit()
        [pscustomobject]@{ Ok = $process.ExitCode -eq 0; TimedOut = $false; Output = @(Get-Content $out) }
    }
    finally { Remove-Item $out, $err -ErrorAction SilentlyContinue }
}

function Test-Network {
    Invoke-Limited docker @('network', 'rm', '--force', $probe) 30 | Out-Null
    $created = Invoke-Limited docker @('network', 'create', $probe) 60
    if ($created.Ok) { Invoke-Limited docker @('network', 'rm', $probe) 30 | Out-Null }
    $created.Ok
}

function Get-SleepLength {
    $wake = Get-WinEvent -MaxEvents 1 -ErrorAction SilentlyContinue -FilterHashtable @{
        LogName = 'System'; ProviderName = 'Microsoft-Windows-Power-Troubleshooter'; Id = 1
    }
    if (-not $wake) { return 'unknown' }
    $data = @{}
    ([xml]$wake.ToXml()).Event.EventData.Data | ForEach-Object { $data[$_.Name] = $_.'#text' }
    $slept = [datetime]$data.WakeTime - [datetime]$data.SleepTime
    '{0}h{1:00}m' -f [math]::Floor($slept.TotalHours), $slept.Minutes
}

function Write-Result($text) {
    $stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    Add-Content $Log "$stamp slept=$(Get-SleepLength) $text"
}

try {
    if (-not (Get-Process 'Docker Desktop' -ErrorAction SilentlyContinue)) {
        Write-Result 'result=docker-off'
        return
    }
    if (Test-Network) {
        Write-Result 'result=ok'
        return
    }
    if ($CheckOnly) {
        Write-Result 'result=jammed action=none'
        return
    }

    # Listing still works while the network is stuck. Containers without a
    # restart policy would otherwise stay stopped.
    $running = (Invoke-Limited docker @('ps', '--quiet') 30).Output

    Invoke-Limited docker @('desktop', 'stop') 120 | Out-Null
    if ((Invoke-Limited wsl @('--shutdown') 120).TimedOut) {
        Write-Result 'result=jammed action=wsl-shutdown-hung recovered=no'
        (New-Object -ComObject WScript.Shell).Popup(
            'The WSL network is stuck and WSL does not shut down. Reboot the PC.', 0, 'docker-wake', 48) | Out-Null
        return
    }
    Invoke-Limited docker @('desktop', 'start') 300 | Out-Null
    if ($running) { Invoke-Limited docker (@('start') + $running) 180 | Out-Null }

    $recovered = (Test-Network) ? 'yes' : 'no'
    Write-Result "result=jammed action=restarted recovered=$recovered"
}
catch {
    Write-Result "result=error message=$($_.Exception.Message -replace '\s+', ' ')"
    throw
}
