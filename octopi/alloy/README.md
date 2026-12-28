# Alloy on octopi

Sends the Docker logs of the `nexus-audio` Compose project (HOME) to Loki in the
cluster, label `host=octopi`, `role` = the Compose service name.

`ra-root-ca.crt` is the public certificate of the lab's root. It is the only one
Alloy needs to trust.

## Deploy

In Dockhand, a stack from Git:

| Setting | Value |
|---|---|
| Environment | octopi |
| Stack name | `alloy-octopi` |
| Repository and branch | this repository, `main` |
| Compose path | `octopi/alloy/compose.yaml` |

## Notes

- Unsent lines are kept on disk in the volume `alloy-octopi-data` and sent when
  Loki is back.
- The container is limited to 256 MB. The Docker socket is mounted read-only.
- Its own page is `http://127.0.0.1:12345` on octopi.
