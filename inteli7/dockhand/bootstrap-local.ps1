# Register Intel's local Docker socket on a fresh Dockhand installation.
# Run while Dockhand is bound to localhost, before enabling authentication.
$ErrorActionPreference = 'Stop'
$base = 'http://127.0.0.1:3002'
$environments = @(Invoke-RestMethod -Uri "$base/api/environments")
$existing = @($environments | Where-Object { $_.name -eq 'INTELi7' })
if ($existing.Count -gt 0) {
    if ($existing.Count -ne 1 -or $existing[0].connectionType -ne 'socket' -or
        $existing[0].socketPath -ne '/var/run/docker.sock') {
        throw 'INTELi7 already exists with different settings; inspect it before continuing.'
    }
    Write-Output 'INTELi7 local socket is already configured.'
    exit 0
}
$body = @{
    name = 'INTELi7'
    connectionType = 'socket'
    socketPath = '/var/run/docker.sock'
    icon = 'server'
} | ConvertTo-Json
Invoke-RestMethod -Uri "$base/api/environments" -Method Post -ContentType 'application/json' -Body $body | Out-Null
Write-Output 'Registered INTELi7 local Docker socket.'
