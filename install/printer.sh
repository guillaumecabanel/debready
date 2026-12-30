#!/usr/bin/env bash

set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/../lib/common.sh"

# Brother HL-L2310D over USB. brlaser is the free driver; Brother's own .deb is
# i386-only LPR glue and not needed for this model.
apt_install cups printer-driver-brlaser

QUEUE="Brother_HL-L2310D"

if lpstat -p "$QUEUE" >/dev/null 2>&1; then
  skip "queue $QUEUE already exists"
  exit 0
fi

# The usb backend only reports a printer that is plugged in and powered on, so
# on a fresh machine there may be nothing to bind the queue to yet: just say so
# and let a later `./install.sh printer` finish the job.
uri="$(sudo lpinfo --include-schemes usb -v 2>/dev/null | awk '/HL-L2310D/ && !s { print $2; s = 1 }' || true)"
if [ -z "$uri" ]; then
  skip "HL-L2310D not detected on USB — plug it in, power it on, re-run: install.sh printer"
  exit 0
fi

model="$(lpinfo -m 2>/dev/null | awk '/HL-L2310D/ && !s { print $1; s = 1 }' || true)"
[ -n "$model" ] || die "brlaser has no PPD for the HL-L2310D (lpinfo -m)"

sudo lpadmin -p "$QUEUE" -E -v "$uri" -m "$model" \
  -D "Brother HL-L2310D" -L "USB" -o PageSize=A4
sudo lpadmin -d "$QUEUE"
