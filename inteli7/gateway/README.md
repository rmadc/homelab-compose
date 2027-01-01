# Gateway on INTELi7

Caddy serves HTTPS for what runs on this PC: `semaphore.ra.mad` so far. Each
name needs a DNS record pointing at INTELi7 (homelab-ansible, `roles/dns`).

The certificate comes from the home Vault over ACME and lasts 90 days. Renewing
needs Vault unsealed and this PC reachable on 443.

```powershell
pwsh .\inteli7\gateway\deploy.ps1          # preview
pwsh .\inteli7\gateway\deploy.ps1 -Apply
```

The running copy is in `%LOCALAPPDATA%\homelab\gateway`. Do not edit it.
