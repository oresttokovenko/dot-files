# Chezmoi Setup: Personal and Work

This repo (`oresttokovenko/dot-files`, public) is the personal config and the base for every machine. A work machine uses a private work repo that merges this one. Every machine has exactly one chezmoi context: `~/.local/share/chezmoi`, plain `chezmoi` commands, no second source or config.

## Two Repos, One Direction

| | Personal machine | Work machine |
|---|---|---|
| Source | `~/.local/share/chezmoi` | `~/.local/share/chezmoi` |
| `origin` | `oresttokovenko/dot-files` | private work repo (work GitHub org) |
| This repo on that machine | `origin` | `base/main`, fetched by URL; no remote |

Changes flow personal → work only. The work machine fetches this repo by URL into `base/main`, merges it into the work repo, resolves conflicts there, and pushes the result to the work repo. Work policy forbids adding this repo as a remote, so there is nothing to push to it by mistake.

This repo is public: keep work values (email, models, vendors, hosts, credentials) out of it. They live in the work repo.

## Where Work Differences Go

In order of preference:

1. **Work-only files**: files this repo never contains, so merges never conflict on them. The hooks below exist for this. Work-only ignore rules go in a `.chezmoiignore` inside a source subdirectory (it applies only to that subdirectory, patterns relative to it) rather than in the shared root `chezmoi/.chezmoiignore`.
2. **Edit a shared file in the work repo**: git merges it cleanly as long as this repo does not change the same lines. Resolve conflicts at merge time.
3. **Template in this repo** (`.tmpl` with a generic condition): only for a line both sides keep changing. Edit templates with `chezmoi edit`; `re-add` skips them.

| Target | Lives in | Notes |
|--------|----------|-------|
| `~/.zshrc` | This repo | Sources `~/.zshrc.local` near the end |
| `~/.zshrc.local` | Work repo only | Work PATH, aliases, VPN helpers, `PI_CODING_AGENT_DIR` override |
| `~/.gitconfig` | This repo | Includes `~/.gitconfig.local` last, so its values win |
| `~/.gitconfig.local` | Work repo only | Work email, commit signing key |
| `~/.config/pi/agent/**` | This repo | Personal Pi config. Source dir carries `private_` so the directory stays 700 |
| `~/.config/pi/work-agent/**` | Work repo only | Work Pi config and models |
| `~/.config/nvim/**` | This repo | Includes `nvim-version` (the bob-tracked Neovim version) |
| `~/Library/Application Support/bob/config.json` | Not managed | Recreate per machine, see [Neovim version (bob)](#neovim-version-bob) |

### Pi agent directories

`PI_CODING_AGENT_DIR` selects which Pi config a machine reads. The base `.zshrc` sets it to `.../pi/agent`; the work `~/.zshrc.local` points it at `.../pi/work-agent`. Anything derived from it (the `PI_BETTER_RENDER_*` dirs) is exported after the `.zshrc.local` hook so it follows the override.

The work fleet is restricted to the models approved there, so the two directories differ on purpose. Do not copy the personal fleet across, and do not record the approved vendors in this repo.

### Generated files

`chezmoi/dot_config/nvim/nvim-pack-lock.json` and `chezmoi/dot_agents/dot_skill-lock.json` are written by tools. This repo owns them; the work machine takes them as-is:

- On a work machine, re-add specific paths (`chezmoi re-add <target>`), never bare `chezmoi re-add`, so local lockfile churn is not captured.
- On a merge conflict, take this repo's version: `chezmoi git -- checkout --theirs -- <path>`, then `chezmoi git -- add <path>`. This holds for a merge only; during a rebase `--ours` and `--theirs` swap, which is one reason the work flow merges.

### Removing a managed file

Deleting a file from the source stops managing it but leaves every machine's copy in place. To remove it everywhere:

1. On the machine making the change, `chezmoi destroy <target>` (source, home and state in one step).
2. Add the target path to `chezmoi/.chezmoiremove`; `chezmoi apply` deletes it on every other machine.

Never list a path that any repo still manages, including the work repo: chezmoi 2.75 stops every command with `inconsistent state` when a target is both managed and listed. If the work repo needs a file listed here, it deletes that line in its copy of `.chezmoiremove`. Do not list paths another tool still installs (skills from the skills CLI or obsidian-wiki), or every apply will delete them.

## Repository Layout

The repo root is a plain git repository, not the chezmoi source root:

- `chezmoi/`: the actual chezmoi source tree (see `.chezmoiroot`); target paths are relative to it. chezmoi's special files and directories (`.chezmoi.toml.tmpl`, `.chezmoiignore`, `.chezmoiremove`, `.chezmoiscripts/`) must live here, not at the repo root, or chezmoi never reads them
- `chezmoi/.chezmoiscripts/`: `run_` scripts, e.g. the rust toolchain proxies script, which re-runs when the brew `rustup` version changes
- `Brewfile`, `Brewfile.personal`: Homebrew bundles (see below)
- `setup.sh`: new-machine bootstrap; installs Homebrew, runs `brew bundle --file=Brewfile`, then tools not in Homebrew (pi, perlbrew, SDKMAN!, obsidian-wiki, harlequin)
- `macos.sh`: macOS defaults / configuration script
- `CHEZMOI.md`: this file

`chezmoi init --apply` deploys the `chezmoi/` tree; the repo-root scripts come along with the clone and are run manually. After pulling or merging changes that touch `chezmoi/.chezmoi.toml.tmpl`, run `chezmoi init`. Its hash is recorded in the state db on init only, and skipping that step makes every command warn "config file template has changed".

## Setting Up a New Machine

### Personal laptop

```bash
chezmoi init --apply oresttokovenko/dot-files
```

### Work laptop

```bash
chezmoi init --apply "$WORK_DOTFILES_REPO"
```

If the work repo did not start as a copy of this one, the first merge needs `--allow-unrelated-histories`.

### Neovim version (bob)

Bob (installed via `Brewfile`) records the used Neovim version in `~/.config/nvim/nvim-version`, which this repo versions. On a new machine, recreate bob's machine-local config, then install the tracked version:

```bash
mkdir -p "$HOME/Library/Application Support/bob"
cat > "$HOME/Library/Application Support/bob/config.json" <<EOF
{
  "version_sync_file_location": "$HOME/.config/nvim/nvim-version"
}
EOF
bob sync
```

- The path must use `$HOME`, not `~`; bob does not expand `~`.
- `bob use <version>` rewrites the version file (no-op switches skip it); commit the changed file to update the synced version on other machines.

## Daily Operations

### Personal machine

Edit the live file, then pull it into the source and push:

```bash
chezmoi re-add ~/.config/nvim/init.lua
chezmoi git -- add -A
chezmoi git -- commit -m "nvim: <what changed>"
chezmoi git -- push
```

`chezmoi push` also works but takes no commit message. Templated files (`*.tmpl`) are skipped by `re-add`; edit those with `chezmoi edit <target>`. Editing the source first (`chezmoi edit <target>`, then `chezmoi apply`) is equally valid for any file; the chezmoi FAQ lists both.

### Work machine: bring in personal changes

```bash
chezmoi git -- fetch https://github.com/oresttokovenko/dot-files.git +main:refs/remotes/base/main
chezmoi git -- merge base/main         # merge, not rebase; resolve conflicts here
chezmoi diff
chezmoi apply
chezmoi git -- push                    # to the work repo
```

### Work machine: work-only change

Same as the personal flow (`chezmoi re-add <target>`, commit, push); it lands in the work repo only.

## Brewfiles

| File | Owner | Notes |
|------|-------|-------|
| `Brewfile` | This repo | Shared tools and apps for every machine; installed by `setup.sh` |
| `Brewfile.personal` | This repo | Personal-only apps |
| `Brewfile.work` | Work repo only | Work-only tools; NOT installed by `setup.sh`. Run `brew bundle --file=Brewfile.work` manually on work machines |

`setup.sh` runs `brew bundle --file=Brewfile` only.
