#!/bin/bash

#==============================================================================
# Arch Linux System Setup Script
# Description: Installs packages, syncs dotfiles to ~/.config and sets up
#              fonts, SDDM and the default shell. Safe to re-run.
#
# Options (environment variables):
#   SDDM_AUTOLOGIN=1   skip the SDDM greeter and log straight into Hyprland
#==============================================================================

set -euo pipefail

#------------------------------------------------------------------------------
# Configuration Variables
#------------------------------------------------------------------------------
readonly DOTNET_INSTALL_URL="https://dot.net/v1/dotnet-install.sh"
readonly BUN_INSTALL_URL="https://bun.sh/install"
readonly NEOVIM_CONFIG_REPO="https://github.com/OpyrusDevOp/Neovim-Config.git"
readonly YAY_REPO="https://aur.archlinux.org/yay.git"
readonly SDDM_THEME="catppuccin-mocha"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR

# Official repository packages (pacman)
readonly PACMAN_PACKAGES=(
  # Core & build
  git base-devel unzip rsync

  # Hyprland desktop
  hyprland hyprlock hypridle hyprpolkitagent xdg-desktop-portal-hyprland
  awww      # wallpaper daemon (animated gif)
  fuzzel    # launcher + power menu
  hyprshot  # screenshots
  adw-gtk-theme

  # Login manager + Catppuccin theme dependencies
  sddm qt6-svg qt6-declarative

  # Terminal & shell
  kitty fish neovim

  # CLI utilities
  fastfetch fzf fd yazi zellij keychain nvm

  # Audio, media, hardware control
  pipewire-pulse wireplumber playerctl brightnessctl bluez bluez-utils

  # Applications
  feishin   # Jellyfin music client
  discord thunderbird obsidian libreoffice-fresh blender
  gnome-calculator kdeconnect nautilus
)

# AUR packages (yay)
readonly AUR_PACKAGES=(
  wayle             # top bar, notifications, OSD (replaces HyprPanel)
  zen-browser-bin
  jetbrains-toolbox
)

#------------------------------------------------------------------------------
# Utility Functions
#------------------------------------------------------------------------------

print_header() {
  echo -e "\n\033[1;34m#### $1 ####\033[0m"
}

print_info() {
  echo -e "\033[1;32m[INFO]\033[0m $1"
}

print_error() {
  echo -e "\033[1;31m[ERROR]\033[0m $1" >&2
}

#------------------------------------------------------------------------------
# Installation Functions
#------------------------------------------------------------------------------

# Install .NET SDK
install_dotnet() {
  print_info "Installing .NET SDK..."
  local install_script
  install_script=$(mktemp)
  curl -fsSL "$DOTNET_INSTALL_URL" -o "$install_script"
  bash "$install_script" --version latest
  rm -f "$install_script"
}

# Install Bun runtime
install_bun() {
  if command -v bun &>/dev/null || [[ -x "$HOME/.bun/bin/bun" ]]; then
    print_info "Bun already installed, skipping"
    return
  fi
  print_info "Installing Bun runtime..."
  curl -fsSL "$BUN_INSTALL_URL" | bash
}

# Clone the Neovim configuration (backs up any other existing config)
setup_neovim_config() {
  local nvim_config_dir="$HOME/.config/nvim"

  if [[ -d "$nvim_config_dir/.git" ]] &&
    [[ "$(git -C "$nvim_config_dir" remote get-url origin 2>/dev/null)" == "$NEOVIM_CONFIG_REPO" ]]; then
    print_info "Neovim config already present, pulling latest..."
    git -C "$nvim_config_dir" pull --ff-only || print_error "Could not update Neovim config"
    return
  fi

  if [[ -d "$nvim_config_dir" ]]; then
    print_info "Backing up existing Neovim config..."
    mv "$nvim_config_dir" "${nvim_config_dir}.backup.$(date +%s)"
  fi

  print_info "Cloning Neovim configuration..."
  git clone "$NEOVIM_CONFIG_REPO" "$nvim_config_dir"
}

# Install Yay AUR helper
install_yay_helper() {
  if command -v yay &>/dev/null; then
    print_info "Yay already installed, skipping"
    return
  fi

  print_info "Installing Yay AUR helper..."
  local temp_dir
  temp_dir=$(mktemp -d)
  git clone "$YAY_REPO" "$temp_dir/yay"
  (cd "$temp_dir/yay" && makepkg -si --noconfirm)
  rm -rf "$temp_dir"
}

#------------------------------------------------------------------------------
# Main Installation Sections
#------------------------------------------------------------------------------

update_system() {
  print_header "System Update"
  sudo pacman -Syu --noconfirm
}

install_packages() {
  print_header "Package Installation"

  print_info "Installing official packages..."
  sudo pacman -S --noconfirm --needed "${PACMAN_PACKAGES[@]}"

  install_yay_helper

  print_info "Installing AUR packages..."
  yay -S --noconfirm --needed "${AUR_PACKAGES[@]}"

  setup_neovim_config
  install_dotnet
  install_bun
}

# Copy every top-level folder of this repo into ~/.config
sync_config_files() {
  print_header "Dotfiles"
  local dest_config="$HOME/.config"
  mkdir -p "$dest_config"

  for config_dir in "$SCRIPT_DIR"/*/; do
    [[ -d "$config_dir" ]] || continue
    local dir_name
    dir_name=$(basename "$config_dir")

    print_info "Syncing $dir_name..."
    # --delete keeps ~/.config/<dir> identical to the repo. Excluded files are
    # never deleted, which protects state the apps write themselves.
    rsync -a --delete \
      --exclude='.git' \
      --exclude='.gitignore' \
      --exclude='schema.json' \
      --exclude='tombi.toml' \
      --exclude='runtime.toml' \
      "${config_dir%/}" "$dest_config/"
  done

  chmod +x "$dest_config"/hypr/scripts/*.sh 2>/dev/null || true
  print_info "Configuration sync completed"
}

setup_fonts() {
  print_header "Fonts"
  if [[ ! -e "$SCRIPT_DIR/JetBrainsMono.zip" ]]; then
    print_error "JetBrainsMono.zip not found in $SCRIPT_DIR"
    return
  fi
  print_info "Installing JetBrains Mono Nerd Font..."
  sudo mkdir -p /usr/local/share/fonts/ttf
  sudo unzip -oq "$SCRIPT_DIR/JetBrainsMono.zip" -d /usr/local/share/fonts/ttf/
  fc-cache -f
}

setup_sddm() {
  print_header "SDDM"
  local theme_dir="/usr/share/sddm/themes"
  local conf_dir="/etc/sddm.conf.d"
  local conf_file="$conf_dir/10-theme.conf"

  if [[ -e "$SCRIPT_DIR/$SDDM_THEME.zip" ]]; then
    print_info "Installing Catppuccin SDDM theme..."
    sudo mkdir -p "$theme_dir"
    sudo rm -rf "${theme_dir:?}/$SDDM_THEME"
    sudo unzip -oq "$SCRIPT_DIR/$SDDM_THEME.zip" -d "$theme_dir/"
  else
    print_error "$SDDM_THEME.zip not found in $SCRIPT_DIR"
  fi

  if [[ ! -f "$theme_dir/$SDDM_THEME/Main.qml" ]]; then
    print_error "SDDM theme missing at $theme_dir/$SDDM_THEME, greeter will use the default theme"
  fi

  print_info "Writing $conf_file..."
  sudo mkdir -p "$conf_dir"
  # Older versions of this script installed the config as sddm.conf, which
  # sorts after 10-theme.conf and would override it.
  sudo rm -f "$conf_dir/sddm.conf"
  sudo install -m 644 "$SCRIPT_DIR/sddm.conf" "$conf_file"

  if [[ "${SDDM_AUTOLOGIN:-0}" == "1" ]]; then
    print_info "Enabling autologin for $USER..."
    printf '\n[Autologin]\nUser=%s\nSession=hyprland\n' "$USER" | sudo tee -a "$conf_file" >/dev/null
  fi

  local current_dm
  current_dm=$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)
  if [[ "$current_dm" != */sddm.service ]]; then
    print_info "Setting SDDM as the display manager (was: ${current_dm:-none})..."
    sudo systemctl enable --force sddm.service
  fi
}

setup_system() {
  print_header "System Configuration"

  print_info "Creating directory structure..."
  mkdir -p "$HOME"/{Documents,Musics,Pictures,Programs,Videos}
  mkdir -p "$HOME/Projects"/{Softwares,Games}

  print_info "Enabling Bluetooth..."
  sudo systemctl enable --now bluetooth.service || print_error "Could not enable bluetooth"

  if [[ "$(getent passwd "$USER" | cut -d: -f7)" != "/usr/bin/fish" ]]; then
    print_info "Setting fish as the default shell..."
    chsh -s /usr/bin/fish
  fi
}

#------------------------------------------------------------------------------
# Main Execution
#------------------------------------------------------------------------------
main() {
  if [[ $EUID -eq 0 ]]; then
    print_error "Run as a regular user, not root."
    exit 1
  fi
  print_info "Script directory: $SCRIPT_DIR"

  update_system
  install_packages
  sync_config_files
  setup_fonts
  setup_sddm
  setup_system

  print_info "All done! Reboot now, buddy."
}

main "$@"
