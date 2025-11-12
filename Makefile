# Simple Makefile to create namespace and run `helm upgrade --install`
# Usage examples:
#   make deploy ENV=dev                 # uses values.yaml + values.dev.yaml
#   make deploy ENV=stage RELEASE=app   # override defaults
#   make deploy EXTRA_VALUES=custom.yaml

ENV ?= dev
RELEASE ?= satellite
# Default namespace will be release-env (e.g. satellite-prod) unless overridden
NAMESPACE ?= $(RELEASE)-$(ENV)
CHART ?= ./helm
# Values files are relative to the chart directory by default
BASE_VALUES ?= $(CHART)/values.yaml
# allow ENV to map to values-<env>.yaml (e.g. values-prod.yaml)
ENV_VALUES ?= $(CHART)/values-$(ENV).yaml
EXTRA_VALUES ?=
HELM ?= helm
KUBECTL ?= kubectl
TIMEOUT ?= 5m

# Build -f flags only for values files that exist (base, env-specific, plus any EXTRA_VALUES)
VALUES_SOURCES := $(BASE_VALUES) $(ENV_VALUES) $(EXTRA_VALUES)
VALUES_FILES := $(foreach f,$(VALUES_SOURCES),$(if $(wildcard $(f)),-f $(f),))

.PHONY: _show_values
_show_values:
	@echo "Using values files: $(VALUES_FILES)"

.PHONY: all deploy ns dry-run

all: deploy

ns:
	@echo "Ensuring namespace '$(NAMESPACE)' exists..."
	@if ! $(KUBECTL) get namespace $(NAMESPACE) >/dev/null 2>&1; then \
		 echo "Creating namespace $(NAMESPACE)"; \
		 $(KUBECTL) create namespace $(NAMESPACE); \
	fi
	@echo "Waiting for namespace '$(NAMESPACE)' to be Active..."
	@i=0; until [ $$i -ge 10 ] || [ "$$(kubectl get ns $(NAMESPACE) -o jsonpath='{.status.phase}')" = "Active" ]; do \
		echo "  waiting... ($$i)"; sleep 1; i=$$((i+1)); \
	done; \
	if [ "$$(kubectl get ns $(NAMESPACE) -o jsonpath='{.status.phase}')" != "Active" ]; then \
		echo "Namespace $(NAMESPACE) not Active after timeout"; exit 1; \
	fi
	ifeq ($(ENV),prod)
	DEPLOY_PREREQS := ns dry-run
	else
	DEPLOY_PREREQS := ns
	endif

deploy: $(DEPLOY_PREREQS)
		@echo "Helm upgrade --install $(RELEASE) -> $(NAMESPACE) using $(VALUES_FILES)"
		@$(HELM) upgrade --install $(RELEASE) $(CHART) -n $(NAMESPACE) --create-namespace $(VALUES_FILES) --atomic --wait --timeout $(TIMEOUT)

dry-run:
	@echo "Helm dry-run for $(RELEASE) in $(NAMESPACE)"
	@$(HELM) upgrade --install $(RELEASE) $(CHART) -n $(NAMESPACE) $(VALUES_FILES) --dry-run
uninstall:
	@echo "Helm uninstall $(RELEASE) from $(NAMESPACE)"
	@$(HELM) uninstall $(RELEASE) -n $(NAMESPACE)