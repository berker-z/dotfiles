## TODO

- 2026-03-08: Investigate broken IPv6 on laptop Wi-Fi (no global IPv6 route; IPv6 connections fail). Check router/ISP IPv6 config and consider proper IPv6 enablement or disabling IPv6 advertisement if upstream is broken.
- 2026-06-19: ? Investigate whether `org/gnome/desktop/interface.document-font-name` should be managed at all; it may be redundant with `font-name` or affect app/browser font behavior unexpectedly.
- 2026-12-21: The archive project: collect, dedupe and sort years of photos, phone backups and old files from every machine. Plan in `ARCHIVE.md`.
- 2026-12-21: Cornice needs a real settings menu. Settings are now scattered: the watched folders have their own view inside the folders popover, and everything else is Nix options or hidden IPC calls. Design one place to reach them. It should include a visual bar layout editor: drag modules to reorder them, group them into islands or split them out into their own, and add or remove separators. The layout would live in the state file like the folder list.

## Reference

- 2026-08-18: The `~/job-watch/` app (LinkedIn job collector) is served by a
  **systemd user service** `job-watch.service` (declared in `profiles/home/workstation.nix`)
  on `http://127.0.0.1:8791`, loopback-only, enabled + auto-restart. Do NOT start it as a
  stray background process — it's managed by systemd (the linked `linkedin-job-watch`
  Hermes skill fills `~/job-watch/jobs.json`, which the service renders as HTML).
- 2026-08-06: `hermes-agent` is back in `flake.nix` and the independent
  `packages/{graphical,server}.nix` lists without an explicit revision in its input URL. The old
  2026-06-17 pin (`a35b370284ec62b2851c26c23aed526a2c4d50a7`) is no longer needed:
  upstream moved `nix/lib.nix` to `importNpmLock`, which reads integrity hashes out of
  `package-lock.json` instead of a hand-maintained `npmDepsHash`, so the stale-hash
  failure for `hermes-desktop-renderer`/`hermes-tui` cannot recur. Verified by building
  `default`, `tui`, and `desktop` against this flake's locked `nixpkgs`.
  The committed `flake.lock` still pins deployed builds; updating that lock advances the input from upstream `main`.
- 2026-08-06: Hermes Desktop *remote gateway* support is deliberately NOT restored.
  Commit `d003ab6` removed two pieces from `home.nix` that would be needed to bring it
  back: the `~/.local/bin/hermes-desktop-remote` wrapper (reads
  `$XDG_CONFIG_HOME/hermes-desktop/remote.env` for `HERMES_DESKTOP_REMOTE_URL` and
  `HERMES_DESKTOP_REMOTE_TOKEN`, probes the gateway, falls back to the local backend on
  404) plus its `remote.env.example`, and the matching
  `xdg.desktopEntries.hermes-desktop-remote` launcher entry. Recover with
  `git show d003ab6^:home.nix`. Before reusing it, re-check the wrapper's hardcoded
  `/api/profiles/sessions` probe path — it was written against Hermes Desktop 0.x in
  July 2026, so the endpoint may have moved in the currently locked build.
