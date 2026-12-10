You are a coding agent living in my computer. Whenever you need logs, tests, etc, remember that you are capable of running commands like journalctl and the like. As long as it's non-invasive, you can do these things without asking me for permission, for example for diagnostic purposes.

# Purity & Respect

- Preserve Nix purity and established workflows: do not add `extra-allowed-paths`, flake-level hacks, or sandbox breaks; do not force impurity to “make it work.”
- Follow existing patterns and files (e.g., `modules/system/session-environment.nix` for session env vars, host modules for overrides). Ask before introducing new patterns or relocating settings.
- Keep changes minimal and scoped; avoid hardcoding user paths unless already present. Do not touch key material locations unless explicitly requested.
- When unsure, stop and research the correct approach instead of guessing or experimenting in-place. Respect that this config is long-lived and curated.

## Project Structure & Module Organization

- `flake.nix` defines every host through `mkSystem`. Each host composes its system profiles in `hosts/<host>/default.nix` and its Home Manager profiles in `hosts/<host>/home.nix`. Profiles live in `profiles/system/` and `profiles/home/`; host-only hardware and overrides stay in `hosts/<host>/`.
- Check the current host before host-specific work (`hostname` is enough) so changes and validation target the machine you are actually on.
- `modules/` holds reusable modules (Hyprland, cornice, themes, system services). Add a new service as its own file and import it from the profile or host that needs it.
- `packages/graphical.nix` (workstations) and `packages/server.nix` (wired) hold package selections; prefer edits there over scattering package adds.
- `scripts/` contains small helpers (e.g., `updateio.sh` for rebuilds); keep new scripts idempotent and echo status.
- `assets/` stores wallpapers and theme assets. Avoid committing large binaries; reference paths from modules instead.
- No secrets live in this repo. Keys stay in their home-directory locations; never commit tokens, and prefer age/sops-based secrets for anything new.

## Build, Test, and Development Commands

- Validate flake and module integrity: `nix flake check`.
- Build or switch a host: `sudo nixos-rebuild switch --flake .#nixos` (or `.#laptop`). Use `--build-host`/`--target-host` when deploying remotely.
- Quick build without switching: `nix build --no-link .#nixosConfigurations.<host>.config.system.build.toplevel`.
- Prefer `nix build --no-link` for validation builds so Nix does not create a `result` symlink in the repo root.
- Enter the Rust-friendly dev shell: `nix develop .#rusticed`.
- Update + rebuild helper: `./scripts/updateio.sh` (assumes `.#` default system); keep it in sync with flake changes.

## Coding Style & Naming Conventions

- Nix files use two-space indentation and compact attribute sets. Group related options, keep list entries vertically aligned, and favor descriptive attribute names (e.g., `services.hyprpaper.settings`).
- Prefer `alejandra` or `nixfmt-rfc-style` for Nix formatting; run before committing. For shell snippets, keep `#!/usr/bin/env bash` and `set -euo pipefail` on new scripts.
- File naming: lowercase with hyphens; place host-specific overrides under `hosts/<host>/` and shared themes under `modules/themes/`.

## Testing Guidelines

- Match validation to the risk and scope of the change; prefer focused checks for small edits and broader builds for shared or risky changes.
- For risky changes, run `sudo nixos-rebuild test --flake .#<host>` to boot-validate without persisting.
- UI tweaks (Hyprland/cornice) should be smoke-tested in a VM or non-critical session when possible; capture screenshots for review.

## Commit & Pull Request Guidelines

- Use short, present-tense commit messages (`fix hyprpaper preload path`, `refine laptop power settings`).
