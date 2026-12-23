# Prometheus lab

A learning lab on INTELi7 with Docker Desktop. Prometheus collects metrics from
itself.

## Deploy

From `main`, in a normal terminal on INTELi7:

```powershell
pwsh inteli7/prometheus/deploy.ps1
pwsh inteli7/prometheus/deploy.ps1 -Apply
```

The running copy is in `%LOCALAPPDATA%\homelab\prometheus`. Do not edit it.

## Look

| Page | Shows |
|---|---|
| http://localhost:9090/targets | Each target and whether its last scrape worked |
| http://localhost:9090/metrics | The raw metrics that Prometheus exposes about itself |
| http://localhost:9090/query | Results of PromQL queries |

The endpoint link on the targets page does not open in the Windows browser.
Prometheus replaces `localhost` in the link with its own hostname, which is the
container ID. Scraping is not affected. Use the `/metrics` URL above.

## What is kept

Only what answers "what is wrong with this machine or program?": about 40 metrics
per machine and 10 per program. `prometheus.yml` lists them; everything else is
dropped before it is stored. To keep something new, add a rule there, merge and
deploy. What was not kept cannot be recovered.

Samples are kept for one year or 30 GB, whichever comes first. They are in the
volume `prometheus-lab_data`, which has no backup: never run `down -v`.

## Cleaning old history

Dropping a metric in `prometheus.yml` only stops new readings. Old ones stay for
the whole retention period. Delete them after a big cut in what is kept, and
before moving the history to another server.

### What was found (first migration to the short list)

A rehearsal on a copy went from about 28,000 recorded series to about 300:

| Part of the data directory | Before | After deleting |
|---|---|---|
| Blocks (`01...` folders), the filed history | 749 MB, 548 million readings | 18 MB, 6.8 million |
| `wal` and `chunks_head`, the recent writes | 131 MB | 131 MB |

- **Deleting does not shrink the recent writes.** The log of new readings (the
  write-ahead log) is only crossed out, and is discarded by Prometheus' own
  housekeeping every couple of hours. Measured right after deleting, the total
  looks far too big. On the real run, hours later, that log had already been
  tidied and the whole directory was 23 MB straight after deleting.
- For the same reason, deleted series stay listed, empty, for a few hours.
- A graph may change because it was counting something that is now gone. Here,
  received network traffic had counted the cluster's internal pod traffic on top
  of the network card.
- Compare the number of readings of every kept series before and after. The
  script does this.

### Steps

Run these in PowerShell from the repository root, on `main`. Python needs `pyyaml`. There is
a gap of a few minutes in the graphs.

1. Note the data volume and image, then stop Prometheus.

   ```powershell
   $vol = docker inspect prometheus-lab-prometheus-1 --format '{{range .Mounts}}{{if eq .Destination "/prometheus"}}{{.Name}}{{end}}{{end}}'
   $img = docker inspect prometheus-lab-prometheus-1 --format '{{.Config.Image}}'
   docker stop prometheus-lab-prometheus-1
   ```

2. Back the data up.

   ```powershell
   docker volume create prometheus-backup
   docker run --rm --user root --entrypoint sh -v "${vol}:/from:ro" -v prometheus-backup:/to $img -c 'cp -a /from/. /to/ && du -sh /to'
   ```

3. Start a temporary Prometheus on the data, with deleting switched on. Keep the
   retention flags: without them it keeps only 15 days and drops the rest.

   ```powershell
   docker run -d --name promclean -p 127.0.0.1:9099:9090 -v "${vol}:/prometheus" --entrypoint sh $img -c 'echo "global: {}" > /tmp/empty.yml; exec prometheus --config.file=/tmp/empty.yml --storage.tsdb.path=/prometheus --storage.tsdb.retention.time=1y --storage.tsdb.retention.size=30GB --web.enable-admin-api'
   ```

4. Count first, then delete. Stop if the counts look wrong. A job listed here
   that you still scrape under another name would lose its history.

   ```powershell
   python inteli7/prometheus/clean-history.py
   ```

   ```powershell
   python inteli7/prometheus/clean-history.py --delete
   ```

5. Remove the temporary Prometheus and start the real one.

   ```powershell
   docker rm -f promclean
   docker start prometheus-lab-prometheus-1
   ```

6. Look at the Grafana dashboards. Days later, when satisfied, drop the backup.

   ```powershell
   docker volume rm prometheus-backup
   ```

To go back instead of step 6, with `$vol` still set:

```powershell
docker stop prometheus-lab-prometheus-1
```

```powershell
docker run --rm --user root --entrypoint sh -v prometheus-backup:/from:ro -v "${vol}:/to" $img -c 'rm -rf /to/* && cp -a /from/. /to/'
```

```powershell
docker start prometheus-lab-prometheus-1
```

## Pi host metrics

`hosts/octopi/configuration.nix` in `nixos-config` is where `node_exporter` runs as a NixOS service
on `octopi`, with the `systemd` collector for service states. A NixOS deploy
applies it.

The metrics page has no authentication or encryption. The Pi firewall accepts
port 9100 only from INTELi7, at `192.168.1.37`. If that address changes, access
stops until the rule is updated, so reserve the address in the router.

This lab is not fully realistic: Prometheus runs in Docker Desktop on INTELi7, so
it collects nothing while that PC is off or asleep. In production it would run on
an always-on server.

## Windows PCs

`install-windows-exporter.ps1` installs `windows_exporter` (pinned, SHA-256 checked) as a
service on port 9182, with the collectors cpu, memory, logical_disk, net, os and
system. Run it as administrator on the PC. A firewall rule lets only INTELi7
(`192.168.1.37`, and `127.0.0.1` for Prometheus in Docker) reach the port.
THINKPAD ran it on 2026-12-03. `prometheus.yml` has the job `windows` with INTEL
and THINKPAD.

## Concepts

- **Scrape:** Prometheus reads a target's `/metrics` page on a schedule, here
  every 15 seconds.
- **Target:** an address that Prometheus scrapes. `prometheus.yml` lists them.
- **Label:** a `name="value"` pair that separates results of the same metric.
  `{handler="/metrics"}` in a query keeps only the matching results.
- **`up`:** 1 if the last scrape of a target worked, 0 if it failed.
