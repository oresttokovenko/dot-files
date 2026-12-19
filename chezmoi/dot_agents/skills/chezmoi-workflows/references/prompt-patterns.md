**Skill**: [Chezmoi Workflows](../SKILL.md)

## Command Reference

Quick reference for chezmoi commands with expected outputs.

---

## Status Commands

| Command             | Expected Output                                       |
| ------------------- | ----------------------------------------------------- |
| `chezmoi status`    | `M` modified, `A` added, `D` deleted, empty = in sync |
| `chezmoi diff`      | Unified diff, empty = no changes                      |
| `chezmoi managed`   | List of all tracked files                             |
| `chezmoi verify`    | Exit 0 = success, non-zero = drift detected           |
| `chezmoi unmanaged` | Files in target not tracked by chezmoi                |

---

## Tracking Commands

| Command                   | Effect                                         |
| ------------------------- | ---------------------------------------------- |
| `chezmoi add ~/.zshrc`    | Add file to source (commit separately)         |
| `chezmoi re-add ~/.zshrc` | Copy a managed file's home edits into source (skips templates) |
| `chezmoi forget ~/.zshrc` | Stop tracking file (keeps in home)             |

---

## Sync Commands

| Command                  | Effect                                    |
| ------------------------ | ----------------------------------------- |
| `chezmoi apply`          | Deploy source to home directory           |
| `chezmoi apply ~/.zshrc` | Deploy single file                        |
| `chezmoi update`         | Pull from remote + apply — do NOT use in this setup (pull `--rebase` + blind apply); see section 4 of SKILL.md |

---

## Git Commands

All git operations use `chezmoi git --` prefix for portability:

| Command                           | Effect                    |
| --------------------------------- | ------------------------- |
| `chezmoi git -- status`           | Git status of source repo |
| `chezmoi git -- log --oneline -5` | Recent commits            |
| `chezmoi git -- push`             | Push to remote            |
| `chezmoi git -- pull`             | Pull from remote          |
| `chezmoi git -- remote -v`        | Show configured remotes   |

---

## Workflow: Track Changes

```bash
chezmoi status                    # 1. Check what changed
chezmoi diff ~/.zshrc             # 2. Review diff
chezmoi re-add ~/.zshrc           # 3. Copy home edits into source
chezmoi git -- add chezmoi/dot_zshrc   # 4. Stage only your source path
chezmoi git -- commit -m "zsh: <what changed>"   # 5. Commit
chezmoi git -- push               # 6. Push to remote
```

On a work machine, work-only shell settings belong in `~/.zshrc.local`, not the shared `~/.zshrc`.

## Workflow: Sync from Remote

```bash
chezmoi git -- pull --no-rebase   # 1. Pull source changes (merge, no rebase)
chezmoi diff                      # 2. Review what apply would change
chezmoi apply                     # 3. Apply after review
chezmoi verify                    # 4. Verify success
```

Do not use `chezmoi update` (pull `--rebase` + apply). On a work machine, merge the personal base instead:

```bash
chezmoi git -- fetch https://github.com/oresttokovenko/dot-files.git +main:refs/remotes/base/main
chezmoi git -- merge base/main
chezmoi diff && chezmoi apply && chezmoi git -- push
```

## Workflow: Push Changes

```bash
chezmoi status                    # 1. See what drifted
chezmoi re-add <target>...        # 2. Re-add only the files you meant to change
chezmoi git -- add <changed source paths> && chezmoi git -- commit -m "<scope>: <what changed>"   # 3. Commit
chezmoi git -- push               # 4. Push to remote
```

Avoid bare `chezmoi re-add`: it captures every drifted file, including lockfiles and tool-written drift (`~/.gitconfig`, `registry-roles.json`, `settings.json`).

## Workflow: Resolve Conflicts

```bash
/usr/bin/env bash << 'GIT_EOF'
chezmoi git -- status             # 1. Identify conflicts
# Edit conflicted files in $(chezmoi source-path)
chezmoi git -- add <files>        # 2. Stage resolved
chezmoi git -- commit -m "Resolve conflicts"
chezmoi apply                     # 3. Apply to home
chezmoi git -- push               # 4. Push resolution
GIT_EOF
```

---

## Validation Checklist

After major operations:

```bash
chezmoi verify && echo "OK"       # All files match source
chezmoi diff | head               # No unexpected drift
chezmoi git -- status             # No uncommitted changes
```
