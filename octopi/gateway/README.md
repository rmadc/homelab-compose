# Gateway

Caddy, the one HTTPS entry point of octopi, on port 443. It follows the
`gateway` stack on INTELI7, without the login service for now: each site keeps
its own login.

| Name | Goes to |
|---|---|
| `https://nexus.ra.mad` | the Nexus Audio dashboard (HOME, on the host) |
| `https://semaphore.ra.mad` | Semaphore |
| `https://vault.ra.mad` | the spare Vault, only while it runs (homelab-nixos) |

Each name needs a DNS record pointing at octopi.

## Certificates

Caddy signs them itself, so a browser warns until you accept the exception or
trust the root in the `data` volume
(`/data/caddy/pki/authorities/octopi/root.crt`). Losing the volume makes a new
authority.

## Deploy

In Dockhand on the octopi environment: stack name `gateway`, compose path
`octopi/gateway/compose.yaml`. Deploy it before any stack that joins the `proxy`
network. Port 443 must be free.

## Add a site

Join the service to the external network `proxy`, add a block to the Caddyfile
in `caddy/Caddyfile`, and sync this stack. Caddy reloads by itself.
