#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Install Homebrew
InstallHomebrew() {
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)"
}

# Install casks and formulae from the base Brewfile (shared across all machines).
InstallBrewfile() {
    brew bundle --file="$SCRIPT_DIR/Brewfile"
}

# Install Homebrew if not found, then install packages from Brewfile
if ! command -v brew >/dev/null 2>&1; then
    if InstallHomebrew; then
        InstallBrewfile
    else
        echo "Failed to install Homebrew"
        exit 1
    fi
else
    InstallBrewfile
fi

# Install tools not available via Homebrew
# perlbrew: perl version manager. Installs to ~/perl5/perlbrew (not on PATH —
# dot_zshrc sources its etc/bashrc). The installer needs a system perl to run.
InstallPerlbrew() {
    \curl -fsSL https://install.perlbrew.pl | bash
    "$HOME/perl5/perlbrew/bin/perlbrew" init
}

# CPAN modules used by the pi agent tooling and vault scripts.
# HTTP::Tiny ships with Perl; listed so the check documents it as required.
PERL_MODULES=(
    JSON::XS
    YAML::XS
    Text::CSV_XS
    TOML::Tiny
    XML::LibXML
    IO::Socket::SSL
    Mojolicious
    DBI
    DBD::SQLite
    Path::Tiny
    HTTP::Tiny
)

InstallPerlModules() {
    local module missing=()
    for module in "${PERL_MODULES[@]}"; do
        "$HOME/perl5/perlbrew/bin/perlbrew" exec perl -M"$module" -e1 >/dev/null 2>&1 \
            || missing+=("$module")
    done
    if [ "${#missing[@]}" -eq 0 ]; then
        return
    fi
    echo "Installing CPAN modules: ${missing[*]}"
    "$HOME/perl5/perlbrew/bin/perlbrew" exec cpanm --notest "${missing[@]}"
}

InstallSdkman() {
    # The installer needs Bash 4+, which macOS's system Bash (3.2) predates;
    # Homebrew's Bash is installed above, so prefer it when present.
    curl -fsSL "https://get.sdkman.io" -o /tmp/sdkman-install.sh
    if [ -x "$(brew --prefix)/bin/bash" ]; then
        "$(brew --prefix)/bin/bash" /tmp/sdkman-install.sh
    else
        bash /tmp/sdkman-install.sh
    fi
}

InstallPi() {
    git clone https://github.com/badlogic/pi-mono.git "$HOME/pi-mono"
    cd "$HOME/pi-mono"
    npm install
    npm run build
}

InstallObsidianWiki() {
    uv tool install obsidian-wiki
    # --vault scaffolds the vault when it is missing and skips the vault prompt.
    # The only remaining prompt is GitHub sync, which is skipped when stdin is
    # not a TTY; pass --remote <url> to answer it non-interactively.
    obsidian-wiki setup --vault "$HOME/Development/wiki"
}

InstallHarlequin() {
    # Merges the Snowflake and Databricks adapters into the harlequin tool env.
    # --with into an existing install adds the adapter deps in place.
    uv tool install --upgrade --with harlequin-snowflake --with harlequin-databricks harlequin
}

if [ ! -d "$HOME/.sdkman/bin" ]; then
    echo "Installing SDKMAN!..."
    InstallSdkman
fi

if [ ! -x "$HOME/perl5/perlbrew/bin/perlbrew" ]; then
    echo "Installing perlbrew..."
    InstallPerlbrew
fi

InstallPerlModules

# Pi extensions (tool guards) use npm deps via a package.json next to the
# extension files; node_modules is not synced by chezmoi, so install here.
if [ -d "$HOME/.config/pi/agent/extensions" ]; then
    echo "Installing pi extension dependencies..."
    (cd "$HOME/.config/pi/agent/extensions" && npm install --no-fund --no-audit --silent)
fi

if [ ! -d "$HOME/pi-mono" ]; then
    echo "Installing Pi..."
    InstallPi
fi

if ! command -v obsidian-wiki >/dev/null 2>&1; then
    echo "Installing obsidian-wiki..."
    InstallObsidianWiki
fi

# Guard on the adapter (not the binary): harlequin alone can exist without
# adapters; re-running with --with/--upgrade merges them in.
if ! uv tool list 2>/dev/null | grep -q harlequin-snowflake; then
    echo "Installing harlequin (with snowflake + databricks adapters)..."
    InstallHarlequin
fi
