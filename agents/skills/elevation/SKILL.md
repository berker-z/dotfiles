---
name: elevation
description: How to run commands that need root on Berker's machines (nixos-rebuild, systemctl, writes under /etc, dd) locally, over SSH, and in headless sessions where nobody can answer a prompt. Use whenever sudo, pkexec or run0 comes up, or a command fails for lack of privileges.
---

# Running things as root

Run privileged commands yourself instead of asking Berker to paste them. The
password is only ever typed by Berker, into a prompt on his own screen. It never
passes through the agent: not in chat, not on stdin, not in a pipe, not in an
environment variable or a file. So no `sudo -S`, no `echo ... | sudo`, and no
`zenity --password | sudo -S`.

Getting out of the agent's sandbox and getting root are separate steps. Elevated
commands run outside the sandbox.

## First, work out where you are

```bash
[ -n "${WAYLAND_DISPLAY:-}" ] && [ -n "${SUDO_ASKPASS:-}" ] && echo gui || echo headless
```

Anything over SSH counts as headless, even from a workstation. So does every
session on `wired`.

## Local, with a display (nixos, laptop)

`SUDO_ASKPASS` points at a zenity password dialog, declared in the dotfiles. Use it:

```bash
sudo -A nixos-rebuild switch --flake ~/dotfiles#$(hostname)
```

A dialog appears on Berker's screen; he types the password there. Run long
commands like rebuilds in the background and check the result afterwards.

## Headless (wired, or any SSH session)

Nobody can answer a prompt here, so never start one. Always use `sudo -n`, which
fails immediately instead of waiting:

```bash
sudo -n <command>
```

If it fails with "a password is required", stop. Report what needed root and
why, and leave it. Don't retry, don't reach for pkexec or run0 (they'd wait for a
GUI agent that isn't there), and don't suggest weakening sudo to get through.

The one exception is deploying wired, which is allowed without a password:

```bash
sudo -n systemctl start flake-reconcile.service
```

It pulls the pushed `main` and switches to it. Push the dotfiles first.

## Root on another machine, from a workstation

- **wired:** `ssh wired sudo -n systemctl start flake-reconcile.service`. No
  password needed.
- **laptop or anything else:** open a visible terminal on Berker's screen that
  runs the exact command, and tell him to type the password there:

  ```bash
  setsid kitty --hold ssh -t laptop sudo -p "'LAPTOP (rebuild) - password for berkerz: '" \
    nixos-rebuild switch --flake /home/berkerz/dotfiles#laptop &
  ```

  Always name the machine and the action in the prompt with `sudo -p`. Window
  titles aren't visible on this desktop, and two identical password prompts
  are impossible to tell apart.

  Pull the dotfiles on the target first, over a normal SSH connection. Then
  check the result over a separate `ssh -o BatchMode=yes` connection; a closed
  window doesn't tell you anything.

Local authorization never carries over to a remote host. A password typed into
the local dialog gives root here only.

## Destructive targets

Before anything that overwrites or erases (dd, mkfs, partitioning, deleting
system state):

1. Resolve the target read-only first: device path, model, serial, size,
   removable flag, mount state; for files, path and checksum.
2. Show Berker the exact target and what will happen, and get a yes.
3. Check the target again right before elevating. Device names change after
   unplugging, unmounting or reconnecting.
4. Pass the program and its arguments directly (`sudo -A dd if=... of=...`)
   rather than wrapping it in `sh -c`.

## Checking that it worked

Authentication succeeding, the dialog closing or the process exiting proves
nothing. Check the state you meant to change: the new system generation
(`readlink /run/current-system`), the service's status, the file's contents or
checksum, the deployed revision (`/var/lib/flake-reconcile/deployed-revision` on
wired).
