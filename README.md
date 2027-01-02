# Homelab Compose stacks

Compose stacks for the homelab, one folder per stack: `<host>/<stack>/`.
The table below identifies which are managed by Dockhand and which use a script
or another deployment path. Each stack README gives its procedure.

Change the committed files here, then deploy using that stack's procedure; do
not edit a managed copy by hand. When moving a running stack, keep its project
and volume names: under new names it starts with empty volumes.

## Where things go

Ask what deploys it.

| Repository | Deployed by | Contains |
| --- | --- | --- |
| `homelab-compose` (this one) | Dockhand | Compose stacks |
| `homelab-terraform` (private) | Terraform | settings of services that have an API |
| `homelab-k8s` | Argo CD | what runs in the cluster |
| `homelab-ansible` (private) | Ansible | setup of the machines Ansible manages |
| `homelab-nixos` | its own rebuild | host configuration of the other machines |

## Stacks

| Stack | Managed by Dockhand |
| --- | --- |
| [inteli7/dockhand](inteli7/dockhand/README.md) | no, by its own script |
| [inteli7/semaphore](inteli7/semaphore/README.md) | no, by its own script |
| [inteli7/wazuh](inteli7/wazuh/README.md) | no, by its own script |
| [octopi/alloy](octopi/alloy/README.md) | no, by hand |
| [octopi/gateway](octopi/gateway/README.md) | yes |
| [octopi/octoprint](octopi/octoprint/README.md) | not yet |

[inteli7/docker-wake](inteli7/docker-wake/README.md) is not a stack: it keeps Docker
on INTELi7 usable after sleep.
