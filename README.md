# Automated Infrastructure Provisioning, Configuration Management and Monitoring System Using Terraform, Ansible and Nagios with a CI/CD Pipeline

**Course:** DevOps Advance Configuration Management (`INT333`)  
**Target Environment:** Windows 11 + WSL2 Ubuntu 24.04 + Docker Desktop (Optimized for 8 GB RAM laptops, zero cloud cost)

---

## 1. Project Introduction
This project implements a complete, reproducible, locally hosted DevOps platform that provisions multi-node Linux infrastructure using **Terraform**, configures services idempotently using **Ansible**, monitors system and application health using **Nagios Core + NRPE**, delivers real alert and recovery emails to **MailHog**, automates operations through a **Makefile**, validates code changes via **GitHub Actions**, and benchmarks detection/recovery latency through automated **failure injection testing**.

## 2. Problem Statement
Manual provisioning, ad-hoc server configuration, and reactive outage discovery cause configuration drift, slow incident response, and unreproducible environments. Academic and local development environments also face strict memory constraints (such as 8 GB RAM laptops) where running full virtual machines or paid cloud instances is impractical.

## 3. Project Objectives
1. Provision isolated, reproducible multi-container Linux infrastructure locally using **Terraform** (`kreuzwerker/docker`).
2. Enforce idempotent configuration management and encrypted secret handling using **Ansible** and **Ansible Vault**.
3. Deploy a three-tier web stack (**Nginx → Flask/Gunicorn → PostgreSQL**) across dedicated containers.
4. Implement proactive host, resource, process, and endpoint monitoring using **Nagios Core** and **NRPE**.
5. Route **WARNING**, **CRITICAL**, and **RECOVERY** email alerts to a local SMTP server (**MailHog**).
6. Automate lifecycle operations (`init`, `plan`, `up`, `configure`, `validate`, `test-app`, `test-db`, `down`) via **Makefile**.
7. Validate infrastructure, configuration, and container builds on every push/PR using **GitHub Actions CI**.
8. Measure real-world failure detection, alerting, and recovery times via automated failure injection (`scripts/failure_test.sh`).

## 4. Technologies Used

| Layer | Technology | Version / Role |
| :--- | :--- | :--- |
| **IaC** | Terraform (`kreuzwerker/docker` `v3.9.0`) | Provisions network, volumes, images, and 5 containers |
| **Configuration Management** | Ansible (`core 2.16.3`) + Vault | Idempotent server roles + encrypted credentials |
| **Container Runtime** | Docker Desktop (WSL2 Linux Engine) | Lightweight Ubuntu 22.04 nodes + MailHog |
| **Web Application** | Python 3.10 + Flask `3.0.3` + Gunicorn `22.0.0` + Supervisor | Sample REST app (`/` and `/health`) |
| **Database** | PostgreSQL `14` (`psycopg2-binary 2.9.9`) | `appdb` / `appuser` backed by `pgdata` volume |
| **Reverse Proxy** | Nginx `1.18.0` | Forwards HTTP `8080` → `web1:8000` |
| **Monitoring** | Nagios Core `4.4.6` + NRPE `4.0.3` + `monitoring-plugins` | 30s check / 15s retry / 3 attempts |
| **Alerting** | `msmtp` + MailHog `v1.0.1` | Local SMTP (`1025`) & web inbox (`8025`) |
| **CI/CD** | GitHub Actions (`ci.yml`) | Terraform check, `ansible-lint`, Docker build |
| **Automation** | GNU Make `4.3` + Bash | Unified CLI workflow & failure testing |

## 5. Architecture

```text
                        ┌─────────────────────────────────────────┐
                        │        Host / Browser (127.0.0.1)       │
                        └──┬──────────────┬───────────────────┬───┘
                           │ :8080        │ :8081             │ :8025
                           ▼              ▼                   ▼
┌───────────────────────────────────────────────────────────────────────────┐
│                      Docker Network: devops_net (172.28.0.0/16)           │
│                                                                           │
│  ┌──────────────────┐   :8000   ┌──────────────────┐   :5432   ┌────────┐ │
│  │ proxy1           ├──────────►│ web1             ├──────────►│ db1    │ │
│  │ 172.28.0.13      │           │ 172.28.0.11      │           │ .0.12  │ │
│  │ Nginx + NRPE     │           │ Flask/Gunicorn   │           │ PG 14  │ │
│  │ SSH: 2213        │           │ Supervisor+NRPE  │           │ +NRPE  │ │
│  │ Mem Limit: 256MB │           │ SSH: 2211 (512MB)│           │ (512MB)│ │
│  └────────▲─────────┘           └────────▲─────────┘           └───▲────┘ │
│           │ NRPE/HTTP                    │ NRPE/HTTP               │      │
│           └──────────────────────┬───────┴─────────────────────────┘      │
│                                  │ NRPE (5666) / TCP 5432                 │
│                        ┌─────────┴──────────┐    SMTP :1025    ┌────────┐ │
│                        │ nagios1            ├─────────────────►│mailhog │ │
│                        │ 172.28.0.14        │                  │ .0.15  │ │
│                        │ Nagios4 + Apache2  │                  │ (128MB)│ │
│                        │ msmtp + SSH: 2214  │                  └────────┘ │
│                        └────────────────────┘                             │
│  Persistent Volumes: pgdata -> db1:/var/lib/postgresql                    │
│                      nagios_data -> nagios1:/var/lib/nagios4              │
└───────────────────────────────────────────────────────────────────────────┘
```

### Container & Port Inventory
All published host ports bind strictly to `127.0.0.1`:

| Container | Static IP | SSH Port (`127.0.0.1`) | Service Port(s) | Memory Limit | Persistent Volume |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `web1` | `172.28.0.11` | `2211 -> 22` | `8000` (internal) | `512 MiB` | — |
| `db1` | `172.28.0.12` | `2212 -> 22` | `5432` (internal) | `512 MiB` | `pgdata` |
| `proxy1` | `172.28.0.13` | `2213 -> 22` | `8080 -> 80` | `256 MiB` | — |
| `nagios1` | `172.28.0.14` | `2214 -> 22` | `8081 -> 80` | `512 MiB` | `nagios_data` |
| `mailhog` | `172.28.0.15` | — | `1025 -> 1025`, `8025 -> 8025` | `128 MiB` | — |

## 6. Folder Structure

```text
DEVOPS/
├── README.md
├── Makefile
├── .gitignore
├── failure_results.csv
├── .github/
│   └── workflows/
│       └── ci.yml
├── app/
│   ├── app.py
│   └── requirements.txt
├── docker/
│   └── node/
│       ├── Dockerfile
│       └── authorized_keys
├── terraform/
│   ├── versions.tf
│   ├── variables.tf
│   ├── main.tf
│   ├── outputs.tf
│   └── modules/
│       ├── network/
│       │   ├── versions.tf
│       │   ├── variables.tf
│       │   ├── main.tf
│       │   └── outputs.tf
│       └── node/
│           ├── versions.tf
│           ├── variables.tf
│           ├── main.tf
│           └── outputs.tf
├── ansible/
│   ├── ansible.cfg
│   ├── inventory.ini
│   ├── site.yml
│   ├── .vault_pass          # gitignored
│   ├── group_vars/
│   │   └── all/
│   │       ├── vars.yml
│   │       └── vault.yml    # encrypted with ansible-vault
│   └── roles/
│       ├── common/
│       ├── nrpe/
│       ├── postgresql/
│       ├── flask_app/
│       ├── nginx/
│       └── nagios/
├── scripts/
│   └── failure_test.sh
└── screenshots/
    └── CHECKLIST.md
```

## 7. Installation Instructions (WSL2 Ubuntu 24.04)

1. Ensure **Docker Desktop** is installed and running on Windows 11 with **WSL2 Integration** enabled for `Ubuntu-24.04`.
2. Inside WSL2 Ubuntu 24.04, install prerequisites:
   ```bash
   sudo apt-get update
   sudo apt-get install -y make unzip python3-pip python3-venv git curl wget gnupg lsb-release ansible ansible-lint
   wget -qO- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
   echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
   sudo apt-get update && sudo apt-get install -y terraform
   ansible-galaxy collection install community.postgresql community.general
   ```
3. Generate the Ed25519 SSH key and export the public key for the Docker node image:
   ```bash
   ssh-keygen -t ed25519 -N "" -f ~/.ssh/devops_key -C "devops@int333"
   cp ~/.ssh/devops_key.pub docker/node/authorized_keys
   ```
4. Create `ansible/.vault_pass` (kept out of Git) if recreating from a fresh clone, then run `make init` and `make up`.

## 8. Terraform Implementation
- **Provider:** `kreuzwerker/docker` (`~> 3.0`, resolved to `v3.9.0`) with optional `DOCKER_HOST` detection in `Makefile` (`unix:///var/run/docker.sock` or Docker Desktop's WSL2 guest proxy socket).
- **Modules:**
  - `terraform/modules/network`: Provisions `devops_net` bridge network (`172.28.0.0/16`, gateway `172.28.0.1`).
  - `terraform/modules/node`: Reusable container module configuring `hostname`, static IPv4 (`networks_advanced`), `127.0.0.1` port bindings, persistent `volumes`, `memory` & `memory_swap` limits, and `unless-stopped` restart policy.
- **Root Stack (`terraform/main.tf`):** Builds `devops-node:latest` from `docker/node/`, pulls `mailhog/mailhog:v1.0.1`, creates `pgdata` and `nagios_data`, provisions the 4 managed Linux nodes using `for_each = var.nodes`, and provisions `mailhog`.

## 9. Ansible Implementation
Because Docker containers do not run `systemd`, all roles use SysV `service` and `supervisorctl` instead of `systemctl`:
- **`common`:** Installs utilities (`acl`, `curl`, `wget`, `net-tools`, `dnsutils`, `procps`, `iputils-ping`, etc.) and validates Docker internal DNS resolution across all 5 nodes.
- **`nrpe`:** Installs `nagios-nrpe-server` and `monitoring-plugins`, deploys custom `/usr/lib/nagios/plugins/check_mem`, restricts `allowed_hosts=127.0.0.1,172.28.0.14`, and registers CPU, memory, disk, and process checks (`devops_checks.cfg`).
- **`postgresql`:** Installs PostgreSQL 14 on `db1`, tunes `shared_buffers = 64MB` and `max_connections = 50`, creates `appuser` and `appdb` using Vault credentials, and restricts `pg_hba.conf` to `172.28.0.11/32` (`web1`) with `scram-sha-256`.
- **`flask_app`:** Installs Python venv & Supervisor on `web1`, deploys `app/app.py` to `/opt/flask_app`, creates `/var/log/flask_app` owned by `devops`, and runs Gunicorn (2 workers on port `8000`) under Supervisor with DB credentials injected via environment variables.
- **`nginx`:** Installs Nginx on `proxy1`, removes the default site, configures reverse proxy to `http://172.28.0.11:8000`, validates syntax (`nginx -t`), and starts Nginx.
- **`nagios`:** Installs Nagios Core `4.4.6`, Apache2, `monitoring-plugins`, `nagios-nrpe-plugin`, and `msmtp`; sets `interval_length=1` for second-accurate intervals; deploys hosts/services/contacts/commands; runs `nagios4 -v /etc/nagios4/nagios.cfg` before restarting.

## 10. Application Deployment
`app/app.py` exposes two JSON endpoints via Gunicorn (`web1:8000`) fronted by Nginx (`http://127.0.0.1:8080`):
- `GET /` → HTTP `200`: `{"message": "DevOps INT333 demo application", "status": "running"}`
- `GET /health` → Connects to PostgreSQL (`db1:5432`, `appdb`), executes `SELECT 1;`, returns HTTP `200` (`{"database": "connected", "status": "healthy"}`) when healthy or HTTP `503` when the database is unreachable.

## 11. Nagios Configuration
Accessible at `http://127.0.0.1:8081/nagios4/` (`check_interval = 30s`, `retry_interval = 15s`, `max_check_attempts = 3`):
- **Monitored Hosts:** `web1` (`172.28.0.11`), `db1` (`172.28.0.12`), `proxy1` (`172.28.0.13`)
- **NRPE Checks (all 3 hosts):**
  - `CPU Load`: Warning `2.0`, Critical `4.0`
  - `Memory Usage`: Warning `80%`, Critical `90%`
  - `Root Disk Space`: Warning `20%` free, Critical `10%` free
- **Process Checks (NRPE):** `Gunicorn Process` (`web1`), `PostgreSQL Process` (`db1`), `Nginx Process` (`proxy1`)
- **Service Checks:** `Flask Health Endpoint` (`web1:8000/health`), `PostgreSQL TCP Port` (`db1:5432`), `Nginx HTTP Service` (`proxy1:80/`), `Nginx Proxied Flask Health` (`proxy1:80/health`)

## 12. MailHog Notifications
`nagios1` sends alerts through `msmtp` (`/etc/msmtprc`) to `172.28.0.15:1025` (`mailhog`) using `notify-host-by-msmtp` and `notify-service-by-msmtp` for `w,u,c,r` (WARNING, UNKNOWN, CRITICAL, RECOVERY) states. Received messages are inspected in the MailHog web UI at `http://127.0.0.1:8025` and queried programmatically via `http://127.0.0.1:8025/api/v2/messages`.

## 13. GitHub Actions Pipeline
[`.github/workflows/ci.yml`](.github/workflows/ci.yml) defines **DevOps Project CI** on `push` and `pull_request` with three independent jobs:
1. **`terraform`:** `terraform fmt -check -recursive`, `terraform init -backend=false`, `terraform validate`.
2. **`ansible`:** Installs Python 3.12, Ansible, `ansible-lint`, `community.postgresql`, `community.general`, and runs `ansible-lint site.yml`.
3. **`docker`:** Builds `docker/node/Dockerfile` via Docker Buildx without pushing.

## 14. Failure Testing
`scripts/failure_test.sh` automates fault injection and recovery measurement:
1. **`make test-app`:** Runs `supervisorctl stop flask_app` on `web1`, polls `/var/log/nagios4/nagios.log` for first `CRITICAL;SOFT;1`, `CRITICAL;HARD`, `SERVICE NOTIFICATION`, verifies arrival of the `PROBLEM` email in MailHog, restarts `flask_app`, and records `RECOVERY OK` + recovery email arrival.
2. **`make test-db`:** Runs `service postgresql stop` on `db1`, measures detection, notification, MailHog `PROBLEM` email, restarts PostgreSQL, and measures recovery.
3. A `trap cleanup EXIT` handler guarantees services are restarted even if the script is interrupted.

## 15. Results

### Observed Idempotency & Validation
- `make validate`: `Success! The configuration is valid.` (`terraform validate`) and `Passed: 0 failure(s), 0 warning(s) on 15 files` (`ansible-lint` production profile).
- Second `ansible-playbook site.yml` run: **`changed=0`, `failed=0`, `unreachable=0`** across `db1`, `nagios1`, `proxy1`, and `web1`.

### Observed Container Resource Usage (`docker stats`)
Total memory used by all 5 containers combined is **~508 MiB** (`176.8 MiB` `web1`, `137.8 MiB` `db1`, `51.65 MiB` `proxy1`, `131 MiB` `nagios1`, `10.79 MiB` `mailhog`).

### Measured Failure Injection Results (`failure_results.csv`)

| Test Case | Failure Time | Detection Time | Alert Time | Recovery Time | Result |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Flask Stop (web1)` | `2026-12-09 06:38:22 UTC` | `11s` | `41s` | `29s` | `PASS` |
| `PostgreSQL Stop (db1)` | `2026-12-09 06:39:51 UTC` | `5s` | `36s` | `26s` | `PASS` |

Verified real emails received in MailHog (`http://127.0.0.1:8025`, 17 total alerts/recoveries including `web1/Gunicorn Process`, `db1/PostgreSQL Process`, `db1/PostgreSQL TCP Port`, `web1/Flask Health Endpoint`, and `proxy1/Nginx Proxied Flask Health`).

## 16. Troubleshooting
- **Windows Port Conflicts on `8080`/`8081`:** On Windows 11 systems with Oracle XE (`OracleXETNSListener` on `8080`) or EDB PEM (`PEMHTTPD-x64` on `8081`), stop those services in an elevated PowerShell (`Stop-Service OracleXETNSListener, PEMHTTPD-x64 -Force`) before starting/restarting `proxy1` and `nagios1`.
- **WSL2 `/mnt/c` World-Writable Directory & Vault Permissions:** WSL2 DrvFs mounts Windows folders with `0777`, causing Ansible to ignore local `ansible.cfg` and treat `.vault_pass` as an executable script. The `Makefile` automatically copies `.vault_pass` to `/tmp/.devops_vault_pass` (`0600`) and exports `ANSIBLE_CONFIG` and `ANSIBLE_VAULT_PASSWORD_FILE`.
- **Docker Socket in WSL2:** If `/var/run/docker.sock` is absent, `Makefile` and `scripts/failure_test.sh` fall back to Docker Desktop's WSL2 socket `/mnt/wsl/docker-desktop/shared-sockets/guest-services/docker.proxy.sock`.
- **Container Restarts:** Because containers run `sshd` as PID 1 without `systemd`, run `make configure` after any Docker Desktop restart to bring up `nagios-nrpe-server`, `postgresql`, `supervisor`, `nginx`, `apache2`, and `nagios4`.

## 17. Commands to Start and Stop the System

```bash
make help        # Display all targets
make init        # Initialize Terraform and Ansible collections
make plan        # Format, validate, and preview Terraform plan
make up          # Provision 5 containers + configure entire stack
make configure   # Re-run Ansible playbook (idempotent)
make status      # View running containers and persistent volumes
make logs        # View recent Flask, Nginx, PostgreSQL, and Nagios logs
make validate    # Run Terraform fmt/validate and Ansible syntax/lint checks
make test-app    # Run Flask failure injection & recovery benchmark
make test-db     # Run PostgreSQL failure injection & recovery benchmark
make down        # Destroy infrastructure (prompts for 'yes' confirmation)
make rebuild     # Confirm, destroy, recreate, and reconfigure stack
```
