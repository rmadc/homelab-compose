# OctoPrint

Serves OctoPrint on port 80 with the `octoprint-data` volume. Dockhand does not
manage it yet: the running container predates this repository. To apply a change,
run `docker compose up -d` from this folder on octopi.

**Recreating the container stops a running print.** Apply changes only while the
printer is idle. This also applies to the day Dockhand takes it over.

## Printer

The host `/dev` directory is visible read-only at `/host-dev`, so the printer can
appear after startup, and the device rule permits USB ACM serial devices. In
OctoPrint, the additional serial port is the stable `/host-dev/serial/by-id/`
path. This exposes host device names, and the rule is not limited to one printer.

## Webcam

mjpg-streamer serves the USB webcam at `/webcam/` on port 80. `CAMERA_DEV` is the
webcam's stable path under `/hd`, a second read-only mount of `/dev`:
mjpg-streamer truncates long device paths, so `/host-dev/video0` fails.

The health check is a camera watchdog: every 30 seconds it asks for a snapshot
and, if none arrives in 10 seconds, kills mjpg-streamer so the image restarts it.
The container's health status says nothing about OctoPrint itself.

Data, plugins and recovery are described in
[octopi operations](https://github.com/rmadc/homelab-nixos/blob/main/docs/octopi-operations.md).
