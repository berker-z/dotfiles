#!/usr/bin/env bash
# Session-start check for the shared agent setup (modules/agents/shared.nix).
# Prints nothing when everything is where it should be; otherwise hook JSON
# whose additionalContext puts the warnings in front of the agent.
set -u

repo="$HOME/dotfiles"
shared="$repo/agents"
warnings=()

[ -d "$shared" ] || exit 0

# Every skill an agent can see should come from the dotfiles (a link into
# agents/skills or a Nix store path) or be a deliberate link into a project.
for dir in "$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.codex/skills"; do
  [ -d "$dir" ] || continue
  for skill in "$dir"/*; do
    [ -e "$skill" ] || continue
    name="${skill##*/}"
    # Claude's own synced skills and Codex's bundled ones manage themselves.
    case "$name" in synced | .system) continue ;; esac
    # Judge by SKILL.md: Home Manager's recursive links (hyperframes.nix) make
    # real directories whose files are store links.
    if [ -e "$skill/SKILL.md" ]; then
      target="$(readlink -f "$skill/SKILL.md")"
    else
      target="$(readlink -f "$skill")"
    fi
    case "$target" in
      /nix/store/* | "$shared"/skills/* | "$HOME"/Projects/*) ;;
      *) warnings+=("unmanaged skill $skill: move it to $shared/skills/$name and rebuild") ;;
    esac
  done
done

# Skills added to the repo but not linked yet.
for skill in "$shared"/skills/*/; do
  name="$(basename "$skill")"
  for dir in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
    [ -e "$dir/$name" ] || warnings+=("skill $name is in the repo but not in $dir: rebuild")
  done
done

# The rule files must stay links; a plain file here gets overwritten on rebuild.
for file in "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md"; do
  [ -L "$file" ] || warnings+=("$file is a plain file, not the link to $shared/global.md: move its changes into global.md")
done

if git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
  dirty="$(git -C "$repo" status --porcelain -- agents | head -5)"
  [ -n "$dirty" ] && warnings+=("uncommitted changes under $shared: $(echo "$dirty" | awk '{print $2}' | paste -sd ' ')")

  # Against the last fetch only, so startup never waits on the network.
  if git -C "$repo" rev-parse '@{u}' >/dev/null 2>&1; then
    # Unpushed commits are normal (pushing waits for my go), so only "behind".
    behind="$(git -C "$repo" rev-list --count 'HEAD..@{u}')"
    [ "$behind" -gt 0 ] && warnings+=("~/dotfiles is $behind commit(s) behind origin: pull it")
  fi
fi

[ ${#warnings[@]} -eq 0 ] && exit 0
message="Agent setup drift (see 'Where agent knowledge goes' in global.md). Tell the user:"
for warning in "${warnings[@]}"; do message+=$'\n'"- $warning"; done

# The hook JSON both Claude Code and Codex read; Codex ignores plain stdout.
message="${message//\\/\\\\}"
message="${message//\"/\\\"}"
message="${message//$'\n'/\\n}"
printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$message"
