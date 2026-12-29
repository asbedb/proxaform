# Caddy Installation

Provisions a Caddy reverse-proxy node after applying common patches and updates.

## Architecture

| Node     | Inventory Group | Role & Services          |
| -------- | --------------- | ------------------------ |
| **VM 1** | `caddy_node`    | Runs Caddy reverse proxy |

---

## Deployment Workflows

Every step can be run using one of two methods:

- **Bootstrapper (`./deploy.sh <playbook>`)**
  Provisions the target VM/infrastructure first, then executes the playbook. Use this for fresh environments where the VM does not yet exist.
- **Direct Ansible (`ansible-playbook -i inventory/hosts.yml <playbook>`)**
  Executes only the configuration playbook against pre-existing infrastructure.

> **Prerequisite:** Update `inventory/hosts.yml` with your target IP addresses before running any playbooks.

---

## Deployment Steps

### Provision & Configure Caddy Node

Applies base OS updates, installs Caddy from the official APT repository, and deploys the `Caddyfile`.

```bash
# Option A: Provision VM + Configure
./deploy.sh playbooks/networking/caddy/01_deploy_caddy.yml

# Option B: Playbook only (existing VM)
ANSIBLE_CONFIG=./ansible.cfg ansible-playbook -i inventory/hosts.yml playbooks/networking/caddy/01_deploy_caddy.yml
```

After setting up a reverse proxy you can create A records which point to your caddy node in a resolver like Technitium to have a custom TLD for your homelab services internally.
