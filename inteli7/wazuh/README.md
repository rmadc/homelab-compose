# Wazuh

A single-node Wazuh (SIEM) lab on INTELi7: manager, indexer and dashboard. The
compose file and configs come from `single-node/` of
[wazuh-docker](https://github.com/wazuh/wazuh-docker), under GPLv2. The head of
`compose.yaml` lists the source and the local changes.

It has its own script because its passwords and private keys must not be in git,
and Dockhand deploys only what git holds.

## Deploy

From `main`, in a normal terminal:

```powershell
pwsh inteli7/wazuh/deploy.ps1
pwsh inteli7/wazuh/deploy.ps1 -Apply
```

The running copy is in `%LOCALAPPDATA%\homelab\wazuh`. Do not edit it.

`.env`, `secrets\` and `config\wazuh_indexer_ssl_certs\` exist only there. They
are not backed up.

## Fresh install

1. `deploy.ps1 -Apply` copies the files and stops, as nothing secret exists yet.
2. In the copy, make the certificates:
   `docker compose -f generate-indexer-certs.yml run --rm generator`
3. In the copy, `pwsh set-passwords.ps1` makes random passwords, writes their
   hashes, starts the stack and loads the users.

## Upgrade

Compare `single-node/` of the new release with this folder, copy over what
changed, keep the local changes and deploy.

## Open it

`https://wazuh.192-168-1-37.nip.io` through the INTELi7 gateway, or
`https://127.0.0.1:5601`. Log in as `admin` with `WAZUH_ADMIN_PASSWORD` from
`.env`. If the browser shows error 500 after a password change, delete the
cookies of that address.

## Limits

- Every port is bound to `127.0.0.1`, so only agents on INTELi7 can connect.
- The gateway does not check the dashboard's certificate.
