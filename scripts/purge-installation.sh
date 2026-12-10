#!/bin/bash
#
# Remove a Sylk Suite installation so the next install.py run starts over:
# the Docker containers, images, volumes and networks (--purge-docker-files)
# and the Debian packages and APT sources install.py added (--purge-files).
#
# Kept: ~/.sylksuite of the user running this script (settings, Managed DNS
# credentials, certificates, logs), which the next install.py run reuses, and
# the OpenSIPS MySQL database. An installation made by an older installer has
# its state copied there from /opt/sylk-suite first.
#
# Usage: scripts/purge-installation.sh [--force-mysql]
#
#   --force-mysql   also drop the OpenSIPS MySQL database (all accounts,
#                   addressbooks and other data stored in it)

set -e

FORCE_MYSQL=0
for arg in "$@"; do
    case "$arg" in
        --force-mysql) FORCE_MYSQL=1 ;;
        -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 1 ;;
    esac
done

INSTALLER="$(cd "$(dirname "$0")/.." && pwd)/install.py"
if [ ! -f "$INSTALLER" ]; then
    echo "Cannot find $INSTALLER" >&2
    exit 1
fi

if [ $FORCE_MYSQL -eq 1 ]; then
    # MariaDB itself is left installed (install.py does not remove it)
    echo "Dropping the OpenSIPS MySQL database..."
    sudo mysql -e "DROP DATABASE IF EXISTS opensips"
fi

sudo python3 "$INSTALLER" --purge-docker-files --purge-files

echo
USER_HOME=$(getent passwd "${SUDO_USER:-$(id -un)}" | cut -d: -f6)
echo "Done. Run install.py again to reinstall; it reuses ${SYLK_STATE_DIR:-$USER_HOME/.sylksuite}."
if [ $FORCE_MYSQL -eq 1 ]; then
    echo "The OpenSIPS database was dropped: install.py creates a new, empty one."
fi
