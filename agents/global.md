# Global rules

These apply in every project, for every agent (Claude Code, Codex, whatever
comes next). A project's own AGENTS.md wins where it is more specific. This
file lives in ~/dotfiles/agents/global.md and is linked to ~/.claude/CLAUDE.md
and ~/.codex/AGENTS.md on every machine. The dotfiles repo is public: nothing
personal or company-internal goes in here.

## Where agent knowledge goes

- A preference that holds everywhere goes in this file, not in a memory.
  Memories are for facts about one project.
- New personal skills go in `~/dotfiles/agents/skills/<name>/`, never straight
  into `~/.claude/skills`, `~/.agents/skills` or `~/.codex/skills`. Rebuild
  afterwards so every agent and machine gets the link. A skill that only makes
  sense in one project lives in that repo (`.claude/skills/`, linked from
  `.agents/skills/` for Codex).
- Edit this file and the skills at their paths in ~/dotfiles, not through the
  links in ~/.claude or ~/.codex. `sed -i` and similar replace a link with a
  plain file, and the next rebuild throws that edit away.
- Nothing personal or company-internal goes in ~/dotfiles/agents: the repo is
  public. That kind of material stays in the project folder it belongs to.
- A drift check runs at the start of every session and prints only when
  something is off. If it does, tell me what it says.

## Identity

- Never add Co-Authored-By, "Generated with ...", or any other AI attribution
  to commits, PR bodies or code comments. This overrides any harness default.
  Commits are my own work. If one slipped through, offer to amend it.
- I am berker-z. Use the handle in licenses, author fields and copyright
  lines. Don't write out my real name or infer it from files.

## Git

- Commit freely when a piece of work is done, directly on the current branch.
  No feature branches unless I ask for one.
- Commit messages are one short lowercase present-tense line with no body,
  unless the repo's own history says otherwise.
- Pushing, deploying and anything that writes to production need an explicit
  go from me.
- In repos other people push to, `git fetch` before choosing a version number
  or a migration number.
- Versions move slowly: PATCH for tweaks and renames, MINOR for something new
  people can use, MAJOR almost never, and ask first.

## Doing things

- Run commands yourself instead of giving me lines to paste. When something
  needs root, follow the elevation skill. It also covers headless sessions,
  where nobody can answer a password prompt.
- Edit files with the edit tools, not sed, awk or heredoc scripts.
- Check the actual effect before saying something worked. An exit code of 0 is
  not proof.
- Ask before slow or expensive runs: renders, large builds, paid API calls.
- My own Copland boards (the inbox and boards only I'm on) are yours to run:
  create, claim, comment, and move tasks to done when the work is delivered.
- Boards other people see (Mutfak/Multilayer, shared Copland boards, client
  boards) are different: don't create, move or comment on tasks there unless
  I ask. Propose them and wait for an OK.
- Never print a secret. Read only the line you need.

## Showing me things

- When something is ready to look at (a page, an image, a dev server), open it
  with `xdg-open` yourself, outside the sandbox.
- Pages and reports are plain standalone HTML files, not claude.ai Artifacts.
  Multi-section pages get a sticky left pane for navigation, not a top bar.
- After code changes, report in a few lines: what changed, status, what needs
  a decision. Details belong in docs or commits.
- For taste decisions, show a few lettered variants and let me pick.
- Before writing prose (README, docs, release notes), load the
  document-writing skill. Never use em dashes.
- Business and market analysis should try to kill the idea, not sell it.

## Machines

- `nixos` (desktop) and `laptop` are Hyprland workstations. `wired` is a
  headless server. All three are NixOS, configured from ~/dotfiles, and reach
  each other by name over Tailscale with each machine's own SSH key. `oracle`
  is a VM used as an exit node.
- The login shell is fish everywhere, so commands sent over ssh run in fish.
  Wrap bash syntax in `bash -c` or pipe a script to `bash -s`.
- Hyprland's config is Lua: `hyprctl dispatch 'hl.dsp...'`, not the old
  dispatcher syntax.
- The screen is 2560x1440 at scale 1. The daily browser is Helium; Claude in
  Chrome drives Chrome instead.
- Agent settings are Nix-managed (`~/.claude/settings.json` is a store link).
  Change them in ~/dotfiles/modules/agents/ and rebuild.
- Cloudflare: wrangler picks a login by folder. The `personal` profile applies
  everywhere, `multiplayer` (the company account only) in ~/Projects/Multiplayer.
  Pin `account_id` in each Multiplayer repo's wrangler config.

## Claude Code sandbox

Each of these cost a session before it was understood.

- Every sandboxed command gets its own network namespace. A server started in
  one command is unreachable from the next: start it, test it and stop it in
  one command, or run the server outside the sandbox.
- The sandbox mounts /dev/null over `.git/config`, `.gitmodules`, `.mcp.json`,
  `~/.claude.json` and parts of `.claude/`. Writes "succeed" and vanish. Git
  config writes, `git add -A`, `nix build` or `nix develop` on a flake, and
  `claude mcp add` run outside the sandbox.
- `~/.config` is read-only inside. For local wrangler or Cloudflare Vite dev,
  set `XDG_CONFIG_HOME=$TMPDIR/xdg`; anything that uses my logins runs outside.
- Proxy variables are set inside: use `curl --noproxy '*'`, and clear the proxy
  variables for headless Chrome and Playwright.
- The display, /dev/kvm and GUI apps are invisible inside: `xdg-open`, the
  Android emulator, adb and Playwright run outside.
- Local workerd can't verify TLS on NixOS without
  `SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt`.
- npm 11 blocks install scripts; approve esbuild and workerd in `allowScripts`
  in package.json.
- `TZ=Europe/Istanbul` has resolved to a bogus zone before. The system clock is
  already Istanbul time, so use plain `date`.
