#!/bin/bash
# Render a QR code for the configured Sylk domain.
# The installer persists settings to ~/.sylksuite/setup.json of the user
# who ran it (via sudo)
# (previously this script sourced a .env file).

set -euo pipefail

USER_HOME=$(getent passwd "${SUDO_USER:-$(id -un)}" | cut -d: -f6)
SETUP_FILE="${SETUP_FILE:-${SYLK_STATE_DIR:-$USER_HOME/.sylksuite}/setup.json}"

if [ ! -f "$SETUP_FILE" ]; then
    echo "Settings file not found: $SETUP_FILE" >&2
    echo "Run install.py first." >&2
    exit 1
fi

FULL_DOMAIN=$(python3 -c '
import json, sys
try:
    with open(sys.argv[1]) as f:
        print(json.load(f)["full_domain"])
except (KeyError, OSError, ValueError) as e:
    sys.exit(f"Could not read full_domain from {sys.argv[1]}: {e}")
' "$SETUP_FILE")

qrencode -t ansiutf8 "$FULL_DOMAIN"
