# Alloy on octopi

Sends the Docker logs of the `nexus-audio` Compose project (HOME) to Loki in the
cluster, label `host=octopi`, `role` = the Compose service name.

`ra-root-ca.crt` is the public certificate of the lab's root. It is the only one
Alloy needs to trust.

## Deploy

By hand, not by Dockhand, until Komodo takes over. From PowerShell at the root
of this repository, on a clean `main`:

```powershell
git archive -o alloy.tar HEAD:octopi/alloy
scp alloy.tar octoprint:alloy.tar
ssh octoprint "rm -rf alloy-octopi && mkdir alloy-octopi && tar -xf alloy.tar -C alloy-octopi && rm alloy.tar && cd alloy-octopi && { echo commit $(git rev-parse HEAD); sha256sum *.*; } > DEPLOYED && docker compose up -d"
Remove-Item alloy.tar
```

`~/alloy-octopi/DEPLOYED` on octopi says which commit is running, with the
hashes of its files. Do not edit the copy there.

## Notes

- Unsent lines are kept on disk in the volume `alloy-octopi-data` and sent when
  Loki is back.
- The container is limited to 256 MB. The Docker socket is mounted read-only.
- Its own page is `http://127.0.0.1:12345` on octopi.
