SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

ROOT_DIR := $(CURDIR)
TF_DIR := $(ROOT_DIR)/terraform
ANSIBLE_DIR := $(ROOT_DIR)/ansible
VAULT_TMP := /tmp/.devops_vault_pass

# Auto-detect Docker Desktop WSL2 guest proxy socket if /var/run/docker.sock is absent
DOCKER_HOST ?= $(shell if [ -S /var/run/docker.sock ]; then echo "unix:///var/run/docker.sock"; elif [ -S /mnt/wsl/docker-desktop/shared-sockets/guest-services/docker.proxy.sock ]; then echo "unix:///mnt/wsl/docker-desktop/shared-sockets/guest-services/docker.proxy.sock"; else echo "unix:///var/run/docker.sock"; fi)
export DOCKER_HOST

export ANSIBLE_CONFIG := $(ANSIBLE_DIR)/ansible.cfg
export ANSIBLE_VAULT_PASSWORD_FILE := $(VAULT_TMP)

define prepare_vault
	sed -i 's/\r$$//' "$(ANSIBLE_DIR)/.vault_pass" 2>/dev/null || true && \
	install -m 600 "$(ANSIBLE_DIR)/.vault_pass" "$(VAULT_TMP)"
endef

.PHONY: help init plan up configure down rebuild test-app test-db status logs validate

help: ## Show available Makefile targets
	@echo "INT333 DevOps Project - Automation Targets"
	@echo "------------------------------------------"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  make %-12s %s\n", $$1, $$2}'

init: ## Initialize Terraform and verify Ansible prerequisites
	@set -e; \
	cd "$(TF_DIR)" && terraform init; \
	ansible-galaxy collection install community.postgresql community.general

plan: ## Format, validate, and show Terraform execution plan
	@set -e; \
	cd "$(TF_DIR)" && terraform fmt -recursive && terraform validate && terraform plan

up: ## Provision infrastructure with Terraform and configure with Ansible
	@set -e; \
	cd "$(TF_DIR)" && terraform apply -auto-approve; \
	$(call prepare_vault); \
	cd "$(ANSIBLE_DIR)"; \
	for i in $$(seq 1 15); do \
		if ansible all -m ping >/dev/null 2>&1; then break; fi; \
		sleep 2; \
	done; \
	ansible-playbook site.yml

configure: ## Run Ansible configuration playbook across all nodes
	@set -e; \
	$(call prepare_vault); \
	cd "$(ANSIBLE_DIR)" && ansible all -m ping && ansible-playbook site.yml

down: ## Destroy Terraform-managed infrastructure (requires confirmation)
	@set -e; \
	read -r -p "WARNING: This will destroy all 5 containers and volumes. Type 'yes' to confirm: " confirm; \
	if [ "$$confirm" != "yes" ]; then \
		echo "Aborted."; \
		exit 1; \
	fi; \
	cd "$(TF_DIR)" && terraform destroy -auto-approve

rebuild: ## Safely recreate the entire infrastructure and reconfigure with Ansible
	@set -e; \
	read -r -p "WARNING: This will destroy and recreate all containers. Type 'yes' to confirm: " confirm; \
	if [ "$$confirm" != "yes" ]; then \
		echo "Aborted."; \
		exit 1; \
	fi; \
	cd "$(TF_DIR)" && terraform destroy -auto-approve && terraform apply -auto-approve; \
	$(MAKE) configure

test-app: ## Run automated Flask application failure & recovery test
	@bash "$(ROOT_DIR)/scripts/failure_test.sh" --app

test-db: ## Run automated PostgreSQL failure & recovery test
	@bash "$(ROOT_DIR)/scripts/failure_test.sh" --db

status: ## Show status of project Docker containers, network, and volumes
	@echo "=== Project Containers ==="
	@docker ps -a --filter "network=devops_net" --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"
	@echo ""
	@echo "=== Persistent Volumes ==="
	@docker volume ls | grep -E "DRIVER|pgdata|nagios_data" || true

logs: ## Show recent application, proxy, database, and Nagios logs
	@echo "=== web1 (Flask / Gunicorn) ==="
	@docker exec web1 tail -n 15 /var/log/flask_app/error.log 2>/dev/null || true
	@echo "=== proxy1 (Nginx) ==="
	@docker exec proxy1 tail -n 15 /var/log/nginx/error.log 2>/dev/null || true
	@echo "=== db1 (PostgreSQL) ==="
	@docker exec db1 tail -n 15 /var/log/postgresql/postgresql-14-main.log 2>/dev/null || true
	@echo "=== nagios1 (Nagios Core) ==="
	@docker exec nagios1 tail -n 20 /var/log/nagios4/nagios.log 2>/dev/null || true

validate: ## Validate Terraform formatting/config and Ansible syntax/lint
	@set -e; \
	cd "$(TF_DIR)" && terraform fmt -check -recursive && terraform validate; \
	$(call prepare_vault); \
	cd "$(ANSIBLE_DIR)" && ansible-playbook site.yml --syntax-check && ansible-lint site.yml
