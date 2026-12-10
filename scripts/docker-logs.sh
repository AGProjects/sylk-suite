#!/bin/bash
. "$(dirname "$0")/compose-lib.sh"
$COMPOSE --env-file "$ENV_FILE" logs -f
