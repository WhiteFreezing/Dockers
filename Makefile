SHELL       := /usr/bin/env bash
.SHELLFLAGS := -eu -o pipefail -c
.ONESHELL:

REGISTRY ?= ghcr.io/whitefreezing/java
VENDOR   ?= adoptium
JAVA     ?= 21
PLATFORM ?= linux/amd64,linux/arm64

BASE := $(shell jq -r --arg v "$(VENDOR)" --arg j "$(JAVA)" \
  '.vendors[$$v].image | gsub("\\{version\\}"; $$j)' versions.json)
TAG  := $(REGISTRY):$(VENDOR)-$(JAVA)

.PHONY: help stage build push build-all test lint clean

help: ## Show this help
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

stage: ## Copy templates/Dockerfile + entrypoint.sh into ./build (build context)
	@mkdir -p build
	@cp templates/Dockerfile build/Dockerfile
	@cp entrypoint.sh        build/entrypoint.sh

build: stage ## Build one image for the local arch — VENDOR=adoptium JAVA=21 by default
	docker buildx build --load \
	  --platform linux/$$(uname -m | sed 's/x86_64/amd64/;s/aarch64/arm64/') \
	  --build-arg BASE_IMAGE=$(BASE) \
	  --build-arg VENDOR=$(VENDOR) \
	  --build-arg JAVA_VERSION=$(JAVA) \
	  --build-arg BUILD_DATE=$$(date -u +%FT%TZ) \
	  --build-arg VCS_REF=$$(git rev-parse --short HEAD 2>/dev/null || echo dev) \
	  -t $(TAG) build

push: stage ## Build + push multi-arch to GHCR
	docker buildx build --push \
	  --platform $(PLATFORM) \
	  --build-arg BASE_IMAGE=$(BASE) \
	  --build-arg VENDOR=$(VENDOR) \
	  --build-arg JAVA_VERSION=$(JAVA) \
	  -t $(TAG) build

build-all: ## Build every (vendor, version) combo locally
	@jq -r '.vendors | to_entries[] as $$v | $$v.value.versions[] | "\($$v.key) \(.)"' versions.json | \
	while read vendor java; do \
	  $(MAKE) build VENDOR=$$vendor JAVA=$$java || exit 1; \
	done

test: build ## Smoke-test the freshly built image
	docker run --rm $(TAG) java -version
	docker run --rm --entrypoint bash $(TAG) -c 'id container && tini --version'

lint: ## Run hadolint + shellcheck locally (same as CI)
	docker run --rm -i hadolint/hadolint < templates/Dockerfile
	shellcheck entrypoint.sh

clean: ## Remove the staged build context
	rm -rf build
