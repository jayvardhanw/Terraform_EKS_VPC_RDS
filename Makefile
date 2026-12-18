ENV ?= dev
TF  ?= terraform

.PHONY: help fmt fmt-check init validate lint plan apply destroy

help:
	@echo "Usage: make <target> ENV=<dev|prod>"
	@echo "Targets:"
	@echo "  fmt        Format all Terraform files recursively"
	@echo "  fmt-check  Check Terraform formatting without modifying files"
	@echo "  init       Initialize Terraform with environment backend config"
	@echo "  validate   Validate Terraform syntax and configuration"
	@echo "  lint       Run tflint across root and modules"
	@echo "  plan       Run terraform plan for ENV (default: dev)"
	@echo "  apply      Apply saved plan for ENV"
	@echo "  destroy    Destroy infrastructure for ENV"

fmt:
	$(TF) fmt -recursive

fmt-check:
	$(TF) fmt -check -recursive

init:
	$(TF) init -reconfigure -backend-config=backend-configs/$(ENV).hcl

validate:
	$(TF) validate

lint:
	tflint --init
	tflint --recursive

plan:
	$(TF) plan -var-file=environments/$(ENV).tfvars -out=$(ENV).tfplan

apply:
	$(TF) apply $(ENV).tfplan

destroy:
	$(TF) destroy -var-file=environments/$(ENV).tfvars
