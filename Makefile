HOSTNAME?=$(shell hostname)

# Enable flakes for hosts without them configured e.g. when bootstrapping
export NIX_CONFIG=extra-experimental-features = nix-command flakes

CLAUDE_CODE_RELEASES=https://downloads.claude.ai/claude-code-releases
CLAUDE_CODE_MANIFEST=overlays/claude-code-manifest.json

# Use nix-output-monitor, if available
ifeq ($(shell command -v nom),)
NIX_OUTPUT_MONITOR=
else
NIX_OUTPUT_MONITOR?=--log-format internal-json -v |& nom --json
endif

.PHONY: default
default: help

.PHONY: all
all: lock test format build ## Lock test format and build

# `nixos-rebuild` will use the current host, if none is specified
.PHONY: build-nixos
build-nixos: ## Build NixOS configuration
	nixos-rebuild build --flake . $(NIX_OUTPUT_MONITOR)

# TODO: Add `bri7`
.PHONY: build-nixos-all
build-nixos-all: ## Build NixOS configuration for all hosts
	nixos-rebuild build --flake . --target-host m625q.lan $(NIX_OUTPUT_MONITOR)
	nixos-rebuild build --flake . --target-host mm.lan $(NIX_OUTPUT_MONITOR)
	nixos-rebuild build --flake . --target-host opx7070.lan $(NIX_OUTPUT_MONITOR)
	nixos-rebuild build --flake . --target-host sid.lan $(NIX_OUTPUT_MONITOR)
	nixos-rebuild build --flake . --target-host x13 $(NIX_OUTPUT_MONITOR)

.PHONY: build-nixos-dry-run
build-nixos-dry-run: ## Build NixOS configuration (dry-run)
	nixos-rebuild dry-build --flake .

.PHONY: build-nixos-diff
build-nixos-diff: ## Show NixOS configuration diff
	nvd diff /run/current-system ./result
# Built-in alternative to `nvd`
#	nix store diff-closures /run/current-system ./result

.PHONY: switch-nixos
switch-nixos: ## Switch NixOS configuration
	nixos-rebuild switch --flake .

.PHONY: bootstrap-hm
bootstrap-hm: ## Bootstrap Home-Manager configuration
	nix shell --inputs-from . nixpkgs#home-manager -c home-manager build --flake .#$(USER)@$(HOSTNAME) $(NIX_OUTPUT_MONITOR)
	nix shell --inputs-from . nixpkgs#home-manager -c home-manager switch --flake .#$(USER)@$(HOSTNAME)

.PHONY: build-hm
build-hm: ## Build Home-Manager configuration
	home-manager build --flake .#$(USER)@$(HOSTNAME) $(NIX_OUTPUT_MONITOR)

.PHONY: build-hm-dry-run
build-hm-dry-run: ## Build Home-Manager configuration (dry-run)
	home-manager build --flake .#$(USER)@$(HOSTNAME) --dry-run

.PHONY: build-hm-diff
build-hm-diff: ## Show Home-Manager configuration diff
	nvd diff /home/$(USER)/.local/state/home-manager/gcroots/current-home ./result

.PHONY: switch-hm
switch-hm: ## Switch Home-Manager configuration
	home-manager switch --flake .#$(USER)@$(HOSTNAME)

.PHONY: news-hm
news-hm: ## Home-Manager news
	home-manager news --flake .#$(USER)@$(HOSTNAME)

.PHONY: build
build: build-nixos build-hm ## Build

.PHONY: build-dry-run
build-dry-run: build-nixos-dry-run build-hm-dry-run ## Build (dry-run)

.PHONY: build-distrobox
build-distrobox: ## Build distrobox containers
	distrobox-assemble create --file ~/.config/distrobox/containers.ini

.PHONY: update-distrobox
update-distrobox: ## Update distrobox containers
	distrobox upgrade --all

.PHONY: modify-secrets
modify-secrets: ## Modify secrets
	nix shell --inputs-from . nixpkgs#sops -c sops --indent 2 secrets/secrets.yaml

.PHONY: update-secrets
update-secrets: ## Update secrets for added/removed keys
	nix shell --inputs-from . nixpkgs#sops -c sops --indent 2 updatekeys secrets/secrets.yaml

.PHONY: test
test: ## Test
	nix flake check

.PHONY: hooks
hooks: ## Run hooks
	nix develop --command pre-commit run --all-files

.PHONY: format
format: ## Format source
	nix fmt

.PHONY: lock
lock: ## Update lock file
	nix flake update

.PHONY: update-claude
update-claude: ## Update Claude Code manifest to latest release
	@version="$$(curl -fsSL $(CLAUDE_CODE_RELEASES)/latest)" && \
	curl -fsSL "$(CLAUDE_CODE_RELEASES)/$$version/manifest.zst.json" | jq -je . > $(CLAUDE_CODE_MANIFEST).tmp && \
	mv $(CLAUDE_CODE_MANIFEST).tmp $(CLAUDE_CODE_MANIFEST)
	@echo "Claude Code manifest updated to $$(jq -r .version $(CLAUDE_CODE_MANIFEST))"

.PHONY: clean
clean: ## Garbage collect
	nix-collect-garbage --delete-older-than 30d

.PHONY: clean-distrobox
clean-distrobox: ## Remove distrobox containers
	distrobox-assemble rm --file "$(HOME)/.config/distrobox/containers.ini"
	rm -rf "$(HOME)"/distrobox/*

.PHONY: optimise
optimise: ## Optimise Nix store
	nix-store --optimise

.PHONY: help
help: ## This menu
	@grep -P "##\s(.*)$$" $(MAKEFILE_LIST) | sed 's/:.*##/:/'
