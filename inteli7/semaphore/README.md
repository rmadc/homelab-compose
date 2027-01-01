# Semaphore on INTELi7

The lab's Semaphore. Its jobs run only while this PC is on.

**Do not run jobs on both at once.** Each queues only its own jobs, so two runs
could restart two cluster servers together.

## Start

```powershell
pwsh .\inteli7\semaphore\deploy.ps1 -Apply
```

Then make the project and its jobs from `homelab-terraform`:

```powershell
pwsh .\semaphore\apply.ps1 -Url http://localhost:3003 -Workspace inteli7
```

Open <http://localhost:3003> and sign in as `admin`.

## Remove

In `%LOCALAPPDATA%\homelab\semaphore`, `docker compose down -v`. Then delete
that folder, `~\.config\semaphore-secrets` and the Terraform workspace
`inteli7`.
