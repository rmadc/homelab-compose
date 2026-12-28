# Dockhand

The web UI that deploys Compose stacks from git. It runs on INTELi7 and uses
that machine's Docker socket. octopi connects to it through an agent declared in
`homelab-nixos`.

Dockhand cannot deploy itself, so this stack has its own script.

## Deploy

From `main`, in a normal terminal:

```powershell
pwsh inteli7/dockhand/deploy.ps1
pwsh inteli7/dockhand/deploy.ps1 -Apply
```

The running copy is in `%LOCALAPPDATA%\homelab\dockhand`. Do not edit it.

## Fresh install

1. `pwsh inteli7/dockhand/deploy.ps1 -Apply -BindAddress 127.0.0.1`, because
   Dockhand starts with authentication disabled.
2. `.\bootstrap-local.ps1` registers INTELi7 through the API.
3. Open <http://localhost:3002>, enable authentication under Settings and
   confirm that the login works.
4. Deploy again without `-BindAddress`. Windows Firewall may need a rule for
   TCP 3002 from the local subnet.

## Limits

- Plain HTTP: passwords, the agent token and Docker traffic are not encrypted.
- Dockhand controls the Docker daemons it manages.
- The `dockhand_dockhand-data` volume holds the whole setup, including the list
  of stacks, and is not backed up. Keep the project name `dockhand`.

References: <https://dockhand.pro/manual/>
