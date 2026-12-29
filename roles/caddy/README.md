# Caddy

Installs and configures [Caddy](https://github.com/caddyserver/caddy) from the official Cloudsmith APT repository on Debian-based systems, deploys a templated `Caddyfile`, and manages the `caddy` systemd service.

## Requirements

- Target OS: Debian / Ubuntu
- Packages installed automatically by the role:
    - `debian-keyring`
    - `debian-archive-keyring`
    - `apt-transport-https`
    - `curl`

## Role Variables

All variables below can be defined in `defaults/main.yml` and overridden per host or group. They directly control the rendered `/etc/caddy/Caddyfile`.

| Variable                     | Default             | Description                                                                |
| ---------------------------- | ------------------- | -------------------------------------------------------------------------- |
| `caddy_email`                | `admin@example.com` | Email address used for ACME / Let's Encrypt certificate registration.      |
| `caddy_sites`                | `[]`                | List of site definitions rendered into the `Caddyfile`.                    |
| `caddy_sites[].domain`       | _Required_          | Domain name or address block for the site (e.g., `app.example.com`).       |
| `caddy_sites[].upstream`     | _Optional_          | Upstream backend address for `reverse_proxy` (e.g., `127.0.0.1:8000`).     |
| `caddy_sites[].root`         | _Optional_          | Root directory path for serving static files (e.g., `/var/www/static`).    |
| `caddy_sites[].file_server`  | `false`             | Enables Caddy's static `file_server` directive when `true`.                |
| `caddy_sites[].try_files`    | _Optional_          | Fallback rewrite rules (e.g., `{path} /index.html` for SPAs).              |
| `caddy_sites[].encode`       | `true`              | Enables `gzip` and `zstd` response compression when `true`.                |
| `caddy_sites[].headers`      | `{}`                | Dictionary of response headers to set (e.g., `Strict-Transport-Security`). |
| `caddy_sites[].extra_config` | `""`                | Raw Caddyfile directives appended inside the site block.                   |

## Handlers

This role notifies `Reload Caddy` (and optionally `Restart Caddy`) when `/etc/caddy/Caddyfile` changes. Defined in `handlers/main.yml`:

```yaml
---
- name: Reload Caddy
  ansible.builtin.systemd_service:
      name: caddy
      state: reloaded

- name: Restart Caddy
  ansible.builtin.systemd_service:
      name: caddy
      state: restarted
```

## Example Playbook

```yaml
---
- name: Deploy Caddy
  hosts: caddy_node
  become: true

  vars:
      caddy_email: "admin@example.com"

      caddy_sites:
          - domain: "app.example.com"
            upstream: "127.0.0.1:8000"
            encode: true
            headers:
                Strict-Transport-Security: "max-age=31536000; includeSubDomains"
            extra_config: ""

          - domain: "static.example.com"
            root: "/var/www/static"
            file_server: true
            try_files: "{path} /index.html"
            encode: true

  roles:
      - caddy
```

## Testing

A basic `tests/test.yml` is included.

```bash
# Syntax only — no connection made
ansible-playbook -i inventory/hosts.yml roles/caddy/tests/test.yml --syntax-check

# Structural dry run
ansible-playbook -i inventory/hosts.yml roles/caddy/tests/test.yml --check --diff

```

## License

MIT
