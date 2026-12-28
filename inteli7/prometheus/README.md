# Windows metrics

Prometheus runs in the cluster
([homelab-k8s](https://github.com/rmadc/homelab-k8s/tree/main/apps/prometheus)).
What is left here sets up the Windows PCs it scrapes.

`install-windows-exporter.ps1` installs `windows_exporter` (pinned, SHA-256
checked) as a service on port 9182, with the collectors cpu, memory,
logical_disk, net, os and system. Run it as administrator on the PC. Its
firewall rule lets in only the addresses in `-AllowFrom`.
