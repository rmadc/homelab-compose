# Docker after sleep

Waking INTELi7 can leave the network inside WSL stuck
([microsoft/WSL#41622](https://github.com/microsoft/WSL/issues/41622)).
Containers keep running, but Docker cannot create a network or anything that
needs one.

A scheduled task runs `wake.ps1` a minute after every wake. It tries to create a
network. If that works, nothing happens. If not, it restarts WSL and Docker
Desktop, and starts the containers that were running. A restart of WSL also ends
whatever else is running in it.

```powershell
pwsh .\inteli7\docker-wake\deploy.ps1 -Apply
```

## Results

`%LOCALAPPDATA%\homelab\docker-wake\wake.log`, one line per wake:

`wake.transcript.txt` beside it records each step of every run.

| `result` | Meaning |
| --- | --- |
| `ok` | a network could be created |
| `jammed` | it could not; `recovered` says whether the restart helped |
| `docker-off` | Docker Desktop was not running |
| `error` | the script failed |

If jams are frequent, or `action=wsl-shutdown-hung` shows up, shut WSL down
before sleeping instead.

## Remove

```powershell
Unregister-ScheduledTask homelab-docker-wake
```

Then delete `%LOCALAPPDATA%\homelab\docker-wake`.
