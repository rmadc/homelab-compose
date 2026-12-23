# Prometheus

Collects metrics from the homelab machines, on INTELi7. It collects nothing
while that PC is off or asleep. Grafana, Homepage and the gateway on INTELi7
read it at port 9090, which is published only to that PC.

## Deploy

In Dockhand, a stack from Git:

| Setting | Value |
|---|---|
| Environment | INTELi7 |
| Stack name | `prometheus-lab` |
| Repository and branch | this repository, `main` |
| Compose path | `inteli7/prometheus/compose.yaml` |

Change the stack here and let Dockhand sync it. Do not edit it in Dockhand.

## Add a machine

Add the target to `config/prometheus.yml` and sync the stack. Prometheus reloads
the file by itself within 30 seconds. An invalid file is ignored and the old
settings stay; `prometheus_config_last_reload_successful` is then 0.

The machine must run `node_exporter` on port 9100, or `windows_exporter` on 9182.
These pages have no login or encryption, so each machine's firewall lets in only
INTELi7. If the address of INTELi7 changes, those rules must change too.

## Look

| Page | Shows |
|---|---|
| http://localhost:9090/targets | Each target and whether its last scrape worked |
| http://localhost:9090/query | Results of PromQL queries |

The endpoint links on the targets page can name a container ID instead of a
machine. Those do not open in the browser; scraping is not affected.

## Limits

- Samples are kept for 15 days, the default.
- The `data` volume is not backed up.

## Concepts

- **Scrape:** Prometheus reads a target's `/metrics` page on a schedule, here
  every 15 seconds.
- **Target:** an address that Prometheus scrapes. `prometheus.yml` lists them.
- **Label:** a `name="value"` pair that separates results of the same metric.
  `{handler="/metrics"}` in a query keeps only the matching results.
- **`up`:** 1 if the last scrape of a target worked, 0 if it failed.
