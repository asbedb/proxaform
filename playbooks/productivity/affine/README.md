# Affine Installation

Provisions a docker node after applying common patches and updates and runs AFFiNE on it.

## Architecture

| Node     | Inventory Group | Role & Services         |
| -------- | --------------- | ----------------------- |
| **VM 1** | `affine_node`   | Runs Docker with AFFiNE |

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

### Provision & Configure AFFiNE Server

Installs common tools, creates a service user and deploys AFFiNE on the node.

```bash
# Option A: Provision VM + Configure
./deploy.sh playbooks/productivity/affine/01_create_docker_affine_node.yml

# Option B: Playbook only (existing VM)
ANSIBLE_CONFIG=./ansible.cfg ansible-playbook -i inventory/hosts.yml playbooks/productivity/affine/01_create_docker_affine_node.yml

```

## Service Access & Endpoints

| Service    | Protocol / URL                             | Default Credentials     | Notes                                                 |
| ---------- | ------------------------------------------ | ----------------------- | ----------------------------------------------------- |
| **AFFiNE** | `http://<affine_server_ip>:<affine_port>/` | `change on inital load` | Use **HTTP** and change password on initial page load |
|            |

---

> **Security Warning**
> This setup by default uses unencrypted HTTP communication for convenience in an isolated homelab setting. **Do not expose this stack directly to the internet.** Use Ansible Vault for secrets and configure a reverse proxy with TLS termination for production use.
