# Semaphore

A web UI that runs the Ansible playbooks of `homelab-ansible`. It runs on octopi,
outside the cluster it deploys. It only manages the machines in that inventory.

## Secrets

Create them once on octopi, before the first deploy. The container runs as user
1001. The first command asks for the admin password.

```
sudo install -d -m 755 /var/lib/semaphore-secrets
read -rsp "Semaphore admin password: " p && printf %s "$p" | sudo tee /var/lib/semaphore-secrets/admin_password >/dev/null; echo
head -c32 /dev/urandom | base64 | tr -d '\n' | sudo tee /var/lib/semaphore-secrets/access_key >/dev/null
sudo chown 1001 /var/lib/semaphore-secrets/admin_password /var/lib/semaphore-secrets/access_key
sudo chmod 400 /var/lib/semaphore-secrets/admin_password /var/lib/semaphore-secrets/access_key
```

Keep both values in a password manager too.

## Deploy

In Dockhand, a stack from Git:

| Setting | Value |
|---|---|
| Environment | octopi |
| Stack name | `semaphore` |
| Repository and branch | this repository, `main` |
| Compose path | `octopi/semaphore/compose.yaml` |

Change the stack here and let Dockhand sync it. Do not edit it in Dockhand.

## Open it

It listens only on octopi. From your PC:

```
ssh -L 3000:127.0.0.1:3000 octoprint
```

Then open http://localhost:3000 and sign in as `admin`.

## Limits

- One job at a time and 512 MB of memory, because octopi also runs HOME, DNS
  and DHCP.
- The volumes are not backed up.
- The database holds SSH keys that have `sudo` on other machines.
