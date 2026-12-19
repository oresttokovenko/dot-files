# Chezmoi Setup: Personal and Work

This repo (`oresttokovenko/dot-files`, public) is the personal config and the base for every machine. A work machine uses a private work repo that merges this one. Every machine has exactly one chezmoi context: `~/.local/share/chezmoi`, plain `chezmoi` commands, no second source or config.

## Two Repos, One Direction

| | Personal machine | Work machine |
|---|---|---|
| Source | `~/.local/share/chezmoi` | `~/.local/share/chezmoi` |
| `origin` | `oresttokovenko/dot-files` | private work repo (work GitHub org) |
| Extra remote | none | `personal` → this repo, fetch-only |

Changes flow personal → work only. The work machine merges this repo into the work repo, resolves conflicts there, and pushes the result to the work repo. Nothing is ever pushed from a work machine to this repo; the `personal` remote's push URL is disabled to enforce that.

This repo is public: keep work values (email, models, vendors, hosts, credentials) out of it. They live in the work repo.

## Where Work Differences Go

In order of preference:

1. **Work-only files**: files this repo never contains, so merges never conflict on them. The hooks below exist for this.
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
| `~/.config/claude/**` | Work repo only | Work-specific tool configs |
| `~/.config/nvim/**` | This repo | Includes `nvim-version` (the bob-tracked Neovim version) |
| `~/Library/Application Support/bob/config.json` | Not managed | Recreate per machine, see [Neovim version (bob)](#neovim-version-bob) |
| `~/.config/amp/**` | Not managed | `setup.sh` installs amp; config stays machine-local |

### Pi agent directories

`PI_CODING_AGENT_DIR` selects which Pi config a machine reads. The base `.zshrc` sets it to `.../pi/agent`; the work `~/.zshrc.local` points it at `.../pi/work-agent`. Anything derived from it (the `PI_BETTER_RENDER_*` dirs) is exported after the `.zshrc.local` hook so it follows the override.

The work fleet is restricted to the models approved there, so the two directories differ on purpose. Do not copy the personal fleet across, and do not record the approved vendors in this repo.

### Generated files

`chezmoi/dot_config/nvim/nvim-pack-lock.json` and `chezmoi/dot_agents/dot_skill-lock.json` are written by tools. This repo owns them; the work machine takes them as-is:

- On a work machine, re-add specific paths (`chezmoi re-add <target>`), never bare `chezmoi re-add`, so local lockfile churn is not captured.
- On a merge conflict, take this repo's version: `chezmoi git -- checkout --theirs -- <path>`, then `chezmoi git -- add <path>`.

## Repository Layout

The repo root is a plain git repository, not the chezmoi source root:

- `chezmoi/`: the actual chezmoi source tree (see `.chezmoiroot`); target paths are relative to it
- `Brewfile`, `Brewfile.personal`, `Brewfile.work`: Homebrew bundles (see below)
- `setup.sh`: new-machine bootstrap; installs Homebrew, runs `brew bundle --file=Brewfile`, installs amp (curl) and pi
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
chezmoi git -- remote add personal https://github.com/oresttokovenko/dot-files.git
chezmoi git -- remote set-url --push personal DISABLE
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

`chezmoi push` also works but takes no commit message. Templated files (`*.tmpl`) are skipped by `re-add`; edit those with `chezmoi edit <target>`.

### Work machine: bring in personal changes

```bash
chezmoi git -- fetch personal
chezmoi git -- merge personal/main     # resolve conflicts here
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
| `Brewfile.work` | This repo | Work-only tools; NOT installed by `setup.sh`. Run `brew bundle --file=Brewfile.work` manually on work machines |

`setup.sh` runs `brew bundle --file=Brewfile` only.
