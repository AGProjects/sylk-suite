#!/bin/bash
# Run sylkserver in the FOREGROUND using the source tree in
# $SYLK_WORK_DIR/sylkserver, mounted over the installed package via
# $SYLK_WORK_DIR/sylk-suite/docker-compose.debug.yml.
#
# SYLK_WORK_DIR defaults to ~/work of the user running this script (also
# when run with sudo). Set it to use another checkout.
#
# Output shows in the terminal and is appended to ~/sylkserver.log.
# Ctrl+C stops the server. Janus and the rest of the stack are left
# untouched (--no-deps). To go back to the normal setup afterwards:
#   /opt/sylk-suite/scripts/docker-up.sh

. "$(dirname "$0")/compose-lib.sh"

USER_HOME=$(getent passwd "${SUDO_USER:-$(id -un)}" | cut -d: -f6)
export SYLK_WORK_DIR="${SYLK_WORK_DIR:-$USER_HOME/work}"

ENV_FILE=/opt/sylk-suite/logs/docker.env
DEBUG_COMPOSE=$SYLK_WORK_DIR/sylk-suite/docker-compose.debug.yml
LOG_FILE="$USER_HOME/sylkserver.log"

for path in "$SYLK_WORK_DIR/sylkserver/sylk" "$SYLK_WORK_DIR/sylkserver/sylk-server" "$DEBUG_COMPOSE"; do
    if [ ! -e "$path" ]; then
        echo "Missing $path (set SYLK_WORK_DIR to the folder holding the sylkserver and sylk-suite checkouts)" >&2
        exit 1
    fi
done

# darcs does not track the execute bit; the container runs this file directly
[ -x "$SYLK_WORK_DIR/sylkserver/sylk-server" ] || chmod +x "$SYLK_WORK_DIR/sylkserver/sylk-server"

cd /opt/sylk-suite || exit 1

$COMPOSE --env-file $ENV_FILE stop sylkserver

# $COMPOSE starts with sudo, which drops SYLK_WORK_DIR from the environment
${COMPOSE/sudo /sudo SYLK_WORK_DIR=$SYLK_WORK_DIR } --ansi never --env-file $ENV_FILE \
    -f /opt/sylk-suite/docker-compose.yml \
    -f $DEBUG_COMPOSE \
    up --no-deps --no-log-prefix sylkserver 2>&1 | tee -a "$LOG_FILE"
