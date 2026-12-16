#!/usr/bin/env bash

set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/../lib/common.sh"

# Bitwarden desktop, used as the session's SSH agent: keys live in the vault,
# and a sign request asks for an approval in Bitwarden's own window instead of a
# passphrase in GNOME Keyring's modal prompt (which grabs the keyboard, so a
# passphrase could not be pasted from Bitwarden while it was open).
#
# Flatpak rather than the .deb: Bitwarden publishes no apt repo, so the .deb
# would never update. The Flathub listing is verified by bitwarden.com. The
# trade-off is that "unlock with system authentication" is unsupported there;
# unlock with a PIN instead.

APP_ID=com.bitwarden.desktop
AGENT_SOCK="$HOME/.var/app/$APP_ID/data/.bitwarden-ssh-agent.sock"

apt_install flatpak
sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

if flatpak info --system "$APP_ID" >/dev/null 2>&1; then
    skip "$APP_ID already installed"
else
    sudo flatpak install --system --noninteractive flathub "$APP_ID" >/dev/null
fi

# Three things compete to set SSH_AUTH_SOCK at login, and the last one wins:
#
#   gnome-keyring-ssh.desktop  XDG autostart, gnome-keyring-daemon --components=ssh
#   gcr-ssh-agent.socket       ExecStartPost=systemctl --user set-environment …
#   ssh-agent.socket           OpenSSH's, same ExecStartPost trick
#
# Each would override environment.d below, so all three go. Masking the socket
# units matters: disabling the service alone leaves the socket to restart it.
mkdir -p "$HOME/.config/autostart"
cat >"$HOME/.config/autostart/gnome-keyring-ssh.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=SSH Key Agent
Hidden=true
DESKTOP

systemctl --user mask --now gcr-ssh-agent.socket gcr-ssh-agent.service \
    ssh-agent.socket ssh-agent.service >/dev/null 2>&1 \
    || die "could not mask the GNOME/OpenSSH agent units (is the systemd --user manager running?)"

# environment.d feeds the systemd user manager, which GNOME's session (and so
# VSCodium, Alacritty, tmux and zsh) inherits from. A shell-only export would
# miss every GUI app. Absolute path: the generator does not reliably expand $HOME.
#
# If Bitwarden is not running the socket is missing, and ssh falls back to the
# key files in ~/.ssh with a passphrase prompt in the terminal.
mkdir -p "$HOME/.config/environment.d"
printf 'SSH_AUTH_SOCK=%s\n' "$AGENT_SOCK" >"$HOME/.config/environment.d/60-ssh-agent.conf"

# environment.d is read only when the user manager starts, and docker.sh's
# enable-linger keeps that manager alive across logout: a log out/in alone would
# leave the old socket (the masked ssh-agent.socket's) in place until a reboot.
# Push the value into the running manager too, so the next login picks it up.
systemctl --user set-environment SSH_AUTH_SOCK="$AGENT_SOCK"

skip "log out and back in for SSH_AUTH_SOCK to change; then, in Bitwarden: Settings → enable SSH agent"
