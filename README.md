# Homelab Compose stacks

Compose stacks for the homelab, one folder per stack: `<host>/<stack>/`. A stack
here is meant to be deployed from this repository by Dockhand.

Change a stack here and let Dockhand sync it; do not edit it in Dockhand. When
moving a running stack, keep its project and volume names: under new names it
starts with empty volumes.

## Where things go

Ask what deploys it.

| Repository | Deployed by | Contains |
| --- | --- | --- |
| `homelab-compose` (this one) | Dockhand | Compose stacks |
| `homelab-terraform` (private) | Terraform | settings of services that have an API |
| `homelab-k8s` | Argo CD | what runs in the cluster |
| `homelab-ansible` (private) | Ansible | setup of the machines Ansible manages |
| `nixos-config` | its own rebuild | host configuration of the other machines |

`nixos-config` still holds older stacks under `containers/`. Each one moves here
when there is another reason to change it. Nothing new goes there.

## Stacks

| Stack | Managed by Dockhand |
| --- | --- |
| [inteli7/dockhand](inteli7/dockhand/README.md) | no, by its own script |
| [inteli7/prometheus](inteli7/prometheus/README.md) | no, by its own script |
| [inteli7/semaphore](inteli7/semaphore/README.md) | no, by its own script |
| [inteli7/wazuh](inteli7/wazuh/README.md) | no, by its own script |
| [octopi/gateway](octopi/gateway/README.md) | yes |
| [octopi/semaphore](octopi/semaphore/README.md) | yes |
| [octopi/octoprint](octopi/octoprint/README.md) | not yet |

[inteli7/docker-wake](inteli7/docker-wake/README.md) is not a stack: it keeps Docker
on INTELi7 usable after sleep.
