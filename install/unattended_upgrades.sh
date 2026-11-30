#!/usr/bin/env bash

set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/../lib/common.sh"

# Installed here rather than via packages_list, so re-running this one step is
# enough on a machine whose last `packages` run predates it.
apt_install unattended-upgrades

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

# Turns the apt-daily / apt-daily-upgrade timers from "refresh the lists" into
# "refresh and install". Same content dpkg-reconfigure unattended-upgrades writes.
cat >"$tmp" <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
install_file 0644 "$tmp" /etc/apt/apt.conf.d/20auto-upgrades || skip "20auto-upgrades already set"

# Debian's own 50unattended-upgrades already allows trixie (point releases) and
# trixie-security. apt appends list entries across files, so this only adds:
#   - trixie-updates, the urgent stable fixes published ahead of a point release
#   - Chrome and Firefox: neither self-updates on Linux, both are the most
#     exposed software on the machine. Mozilla's origin is a generated
#     "namespaces/moz-fx-…" string, so match on the host instead.
# Docker, VSCodium, mise and Tailscale stay manual (`up`): a docker-ce upgrade
# underneath the running containers is not worth doing unattended.
#
# No automatic reboot: the disk is LUKS-encrypted, so an unattended reboot
# would stop at the passphrase prompt. A new kernel waits for the next boot.
cat >"$tmp" <<'EOF'
// Managed by debready (install/unattended_upgrades.sh). Extends 50unattended-upgrades.
Unattended-Upgrade::Origins-Pattern {
        "origin=Debian,codename=${distro_codename}-updates,label=Debian";
        "origin=Google LLC,label=Google";
        "site=packages.mozilla.org";
};
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-New-Unused-Dependencies "true";
EOF
install_file 0644 "$tmp" /etc/apt/apt.conf.d/52debready-unattended-upgrades || skip "origins already set"

# GNOME Software would otherwise download the same packages through PackageKit
# and offer them as an offline "Restart & Update".
gsettings set org.gnome.software download-updates false
