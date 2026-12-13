# Wrangler auth profiles (work vs personal Cloudflare)

Wrangler is installed globally from unstable (`packages/graphical.nix`, `packages/server.nix`).
Profiles keep one Cloudflare login per account, so there's no more `wrangler logout` / `login`
when moving between work and personal projects.

Profiles are marked experimental in wrangler. Docs: https://developers.cloudflare.com/workers/wrangler/profiles/

## One-time setup (per machine: logins never sync)

```sh
wrangler auth create personal        # browser login, pick the personal account
wrangler auth create work            # browser login, pick the agency account
wrangler auth activate work ~/Projects/Multiplayer
wrangler auth activate personal ~/Projects
wrangler auth list                   # profiles and the folders bound to them
```

Check it in each tree with `wrangler whoami`.

## How it picks an account

`activate` isn't a gh-style global switch. It's a rule: "this folder and everything under it
uses this profile". The closest rule wins, so `cd` into a work project and you get work, and
`cd` into a personal one and you get personal. Nothing to switch.

For each command, highest priority first:

1. `CLOUDFLARE_API_TOKEN` in the environment overrides every profile. Never set it globally.
2. `--profile <name>` on the command, for one-offs: `wrangler deploy --profile work`.
3. The closest folder bound with `wrangler auth activate`.
4. The default login (`wrangler login`).

Keep `account_id` in each project's `wrangler.jsonc` as a safety net: wrangler refuses to run
against an account the profile can't reach instead of deploying to the wrong one.

## If you do want a global switch

Bind a profile to your home folder; everything without a closer rule follows it:

```sh
wrangler auth activate work ~        # "switch to work"
wrangler auth activate personal ~    # "switch back"
```

Pick one style. The folder rules above are the point.

## Notes

- Projects deploy with the wrangler pinned in their own lockfile (`npm run deploy`). The
  global one is for ad-hoc commands and for managing profiles. Profiles are stored once per
  user, so both see them. If an old project wrangler ignores profiles, bump it (profiles
  arrived around 4.106; mutfak pins 4.130).
- Other commands: `wrangler auth deactivate [dir]` removes a folder rule,
  `wrangler auth delete <name>` removes a profile, and `wrangler auth create <name>` again
  re-authenticates an expired one.
