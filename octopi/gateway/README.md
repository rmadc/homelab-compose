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

Caddy gets them from the home Vault over ACME and renews them itself, so any
device that trusts the home root (`ra-root-ca.crt`, its public certificate)
opens these names without a warning. A certificate lasts 90 days; renewing needs
Vault unsealed. The spare Vault's site keeps its own certificate, made from the
copy it restores, and needs none of this.

## Deploy

In Dockhand on the octopi environment: stack name `gateway`, compose path
`octopi/gateway/compose.yaml`. Deploy it before any stack that joins the `proxy`
network. Port 443 must be free.

## Add a site

Join the service to the external network `proxy`, add a block to the Caddyfile
in `caddy/Caddyfile`, and sync this stack. Caddy reloads by itself.
