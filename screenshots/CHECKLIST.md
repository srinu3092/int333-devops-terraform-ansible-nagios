# Project Screenshots Checklist (INT333)

Capture genuine screenshots after verifying each milestone and save them in this `screenshots/` directory:

1. `01_folder_structure.png` — Complete project folder structure (`tree` / VS Code explorer).
2. `02_docker_image_build.png` — `docker build` of `devops-node:latest` and temporary SSH container verification.
3. `03_terraform_validate.png` — `terraform fmt`, `terraform init`, `terraform validate`, and `terraform plan`.
4. `04_terraform_apply.png` — `terraform apply` output creating all 10 resources.
5. `05_docker_containers.png` — `docker ps`, `docker network inspect devops_net`, and `docker volume ls`.
6. `06_ansible_execution.png` — `ansible all -m ping` and initial `ansible-playbook site.yml` run.
7. `07_ansible_idempotency.png` — Second `ansible-playbook site.yml` run showing `changed=0`.
8. `08_flask_homepage.png` — Browser / `curl` output for `http://localhost:8080/`.
9. `09_flask_health.png` — Browser / `curl` output for `http://localhost:8080/health` (HTTP 200).
10. `10_nagios_dashboard.png` — Nagios Core web UI (`http://localhost:8081/nagios4`) showing all hosts (`web1`, `db1`, `proxy1`).
11. `11_nagios_services.png` — Nagios Core Services view showing CPU, Memory, Disk, Process, HTTP, and PostgreSQL checks in `OK` state.
12. `12_mailhog_alerts.png` — MailHog inbox (`http://localhost:8025`) showing CRITICAL and RECOVERY emails.
13. `13_github_actions_ci.png` — GitHub Actions `DevOps Project CI` workflow with all 3 jobs passing.
14. `14_flask_failure_detection.png` — Terminal/Nagios detection of `supervisorctl stop flask_app`.
15. `15_postgresql_failure_detection.png` — Terminal/Nagios detection of `service postgresql stop`.
16. `16_recovery_results.png` — `failure_results.csv` output showing real Detection, Alert, and Recovery times.
