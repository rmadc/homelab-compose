# Semaphore on INTELi7

The lab's Semaphore. Its jobs run only while this PC is on.

**Do not run jobs on both at once.** Each queues only its own jobs, so two runs
could restart two cluster servers together.

## Sign in

<https://semaphore.ra.mad>, through `inteli7/gateway`, with "Sign in with
Keycloak". Semaphore cannot take roles from Keycloak: after a person's first
sign-in, `admin` makes them an administrator under Users, once. Until then they
see no projects.

<http://localhost:3003> stays, for `homelab-terraform`'s script and for `admin`.

## Start

Apply `homelab-terraform` `keycloak/` first, which makes the client secret.

```powershell
pwsh .\inteli7\semaphore\deploy.ps1 -Apply
```

Then make the project and its jobs from `homelab-terraform`:

```powershell
pwsh .\semaphore\apply.ps1 -Url http://localhost:3003 -Workspace inteli7
```

## Remove

In `%LOCALAPPDATA%\homelab\semaphore`, `docker compose down -v`. Then delete
that folder, `~\.config\semaphore-secrets` and the Terraform workspace
`inteli7`.
