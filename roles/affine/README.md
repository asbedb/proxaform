# AFFiNE

Deploys [AFFiNE](https://github.com/toeverything/AFFiNE) on a Docker Container. Creates a dedicated service user, provisions a working directory to download the specified release version subsequently running docker compose.

## Requirements

- Target host must be running docker
- Target host needs outbound network access to fetch docker compose file and build image.

## Role Variables

All variables below are expected in `defaults/main.yml`.

| Variable                      | Description                                                                                                                             |
| ----------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `affine_user`                 | Dedicated system user account created for AFFiNE files (default: `affineusr`).                                                          |
| `affine_group`                | Primary system group created for the AFFiNE user (default: `affinegrp`).                                                                |
| `docker_group`                | Appended system group for the AFFiNE user to have permisions to run the docker process (default: `docker`).                             |
| `affine_path`                 | Directory path where the AFFiNE docker compose file is staged (default: `/var/lib/affine`).                                             |
| `affine_version`              | Pinned version of affine based on release tags - can be found on the [releases page.](https://github.com/toeverything/AFFiNE/releases). |
| `affine_compose_sha256`       | SHA256 of the compose file to ensure integrity of downloaded YML file.                                                                  |
| `affine_server_name`          | Server name - can be changed later via the admin panel (default: `AFFiNE Self-hosted`).                                                 |
| `affine_base_url`             | Base url for the server (default: `http://localhost`).                                                                                  |
| `affine_port`                 | Port for the server (default: `3010`).                                                                                                  |
| `affine_copilot_enabled`      | Intergrated AI features shipped with affine (default: `true`)                                                                           |
| `affine_copilot_byok_enabled` | Bring your own key for copilot features.                                                                                                |
| `affine_container_name`       | Container name (derived from `docker-compose.yml`) used in the restart handler.                                                         |

## Handlers

This role notifies a `Restart AFFiNE` handler when the systemd unit file is updated. Define it in `handlers/main.yml`, e.g.:

```yaml
---
- name: Restart AFFiNE
  community.docker.docker_container:
      name: "{{ affine_container_name }}"
      state: started
```

## Example Playbook

```yaml
- name: Deploy Affine
  hosts: affine_host
  become: yes

  vars:
      affine_user: "affineusr"
      affine_group: "affinegrp"
      docker_group: "docker"
      affine_path: "/var/lib/affine"
      affine_version: "v0.27.5"
      affine_compose_sha256: "sha256:b93e29d5e88e73307547161b18fa799d45feb9841927f5bc0113f02638cfa6bb"
      affine_server_name: "AFFiNE Self-hosted"
      affine_base_url: "http://localhost"
      affine_port: "3010"
      affine_copilot_enabled: true
      affine_copilot_byok_enabled: true
      affine_container_name: "affine_server"

  roles:
      - affine
```

After deployment, AFFiNe is reachable at `http://<host>:{{ PORT }}`.

## Testing

A basic `tests/test.yml` is included.

```bash
# Syntax only — no connection made
ansible-playbook -i inventory/hosts.yml roles/affine/tests/test.yml --syntax-check

# Structural dry run
ansible-playbook -i inventory/hosts.yml roles/affine/tests/test.yml --check --diff

```

## License

MIT
