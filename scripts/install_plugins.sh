#!/bin/bash

# Make the script standalone: source the repo logger if available
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
if [ -f "$SCRIPT_DIR/shared/logger.sh" ]; then
    # shellcheck source=/dev/null
    source "$SCRIPT_DIR/shared/logger.sh"
fi

echo "Installing Oh My Zsh plugins..."

# Setup Homebrew completions
echo "Setting up Homebrew completions..."
if type brew &>/dev/null && brew_prefix="$(brew --prefix)" && [[ -n "$brew_prefix" ]]; then
    brew_site_functions="$brew_prefix/share/zsh/site-functions"

    # Create the completions directory if it doesn't exist
    mkdir -p "$brew_site_functions"

    # Clean up a dangling link created by older versions of this installer.
    # Homebrew's _brew completion already handles the services subcommand.
    services_completion="$brew_site_functions/_brew_services"
    legacy_target="$brew_prefix/opt/brew-services/share/zsh/site-functions/_brew_services"
    if [[ -L "$services_completion" && ! -e "$services_completion" &&
          "$(readlink "$services_completion")" == "$legacy_target" ]]; then
        rm "$services_completion"
    fi

    # Link all Homebrew completions
    brew completions link

    # Update FPATH (initialize if necessary)
    FPATH=${FPATH:-}
    FPATH="$brew_site_functions:${FPATH}"

    # Regenerate completions only if zsh is available
    if command -v zsh >/dev/null 2>&1; then
        zsh -lc 'autoload -Uz compinit && compinit -C -d ~/.cache/zsh/zcompdump'
    else
        echo "Not running in zsh, skipping completion initialization"
    fi
fi

# Create plugins directory
mkdir -p "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins"

# Define plugins to install (avoid associative arrays for macOS bash 3.x)
plugin_names=(
    "zsh-autosuggestions"
    "zsh-syntax-highlighting"
)
plugin_urls=(
    "https://github.com/zsh-users/zsh-autosuggestions"
    "https://github.com/zsh-users/zsh-syntax-highlighting"
)

# Install Homebrew packages needed for plugins (idempotent)
echo "Installing required Homebrew packages..."
packages=(autojump kubectl)
for pkg in "${packages[@]}"; do
    if ! brew list --formula | grep -q "^${pkg}$"; then
        brew install "$pkg"
    fi
done

# Install external plugins
for plugin_index in "${!plugin_names[@]}"; do
    plugin="${plugin_names[$plugin_index]}"
    url="${plugin_urls[$plugin_index]}"
    target_dir="${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/$plugin"
    if [ ! -d "$target_dir" ]; then
        log_info "Installing $plugin..."
        git clone "$url" "$target_dir"
    else
        log_warn "$plugin already installed"
    fi
done

# Verify built-in plugins
log_info "Verifying built-in plugins..."
builtin_plugins=(
    "git"
    "aliases"
    "colored-man-pages"
    "colorize"
    "command-not-found"
    "cp"
    "history"
    "rsync"
    "safe-paste"
    "web-search"
    "docker"
    "pip"
    "python"
    "pyenv"
    "virtualenv"
    "macos"
    "battery"
    "docker-compose"
    "npm"
    "brew"
)

for plugin in "${builtin_plugins[@]}"; do
    if [ ! -d "$ZSH/plugins/$plugin" ]; then
        echo "Warning: Built-in plugin $plugin not found!"
    fi
done

log_success "Plugin installation complete!"
log_info "Please run 'source ~/.zshrc' to activate the changes"
