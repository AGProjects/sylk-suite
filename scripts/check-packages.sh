#!/bin/bash
#
# Check that every Debian package Sylk Suite installs is available in the
# repositories install.py uses, without touching the host's APT setup.
#
# Usage: scripts/check-packages.sh [codename]
#
# The codename defaults to trixie on Debian trixie and bookworm elsewhere,
# the same choice install.py makes. Run it before install.py on a new host,
# or after uploading packages to see what is still missing.

set -u

OPENSIPS_RELEASE="3.6-releases"

if [ $# -ge 1 ]; then
    CODENAME="$1"
else
    CODENAME=bookworm
    if [ -r /etc/os-release ] && grep -q '^VERSION_CODENAME="\?trixie"\?$' /etc/os-release; then
        CODENAME=trixie
    fi
fi

# Installed on the host by install.py (opensips-config-sylkserver and its
# dependencies, plus the components installed explicitly)
HOST_PACKAGES="
opensips-config-sylkserver
opensips
opensips-cli
opensips-mysql-dbschema
opensips-mysql-module
opensips-auth-modules
opensips-presence-modules
opensips-tls-module
opensips-tls-openssl-module
opensips-tlsmgm-module
mediaproxy-common
mediaproxy-dispatcher
mediaproxy-relay
msrprelay
openxcap
python3-application
python3-gnutls
"

# Installed inside the containers (sylkserver and janus images, both with
# the AG Projects repository)
CONTAINER_PACKAGES="
sylkserver
python3-sipsimple
janus
"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/lists/partial" "$TMP/cache/archives/partial" "$TMP/sources.list.d" "$TMP/preferences.d"

for key in https://download.ag-projects.com/agp-debian-key.gpg https://apt.opensips.org/opensips-org.gpg; do
    if ! curl -fsSL "$key" -o "$TMP/$(basename "$key")"; then
        echo "Cannot download $key" >&2
        exit 2
    fi
done

if [ -r /usr/share/keyrings/debian-archive-keyring.gpg ]; then
    DEBIAN_OPTS="signed-by=/usr/share/keyrings/debian-archive-keyring.gpg"
else
    DEBIAN_OPTS="trusted=yes"
fi

cat > "$TMP/sources.list" <<SOURCES
deb [$DEBIAN_OPTS] http://deb.debian.org/debian $CODENAME main
deb [signed-by=$TMP/agp-debian-key.gpg] https://packages.ag-projects.com/debian $CODENAME main contrib
deb [signed-by=$TMP/opensips-org.gpg] https://apt.opensips.org $CODENAME $OPENSIPS_RELEASE
SOURCES

if [ "$CODENAME" = "bookworm" ]; then
    echo "deb [signed-by=$TMP/opensips-org.gpg] https://apt.opensips.org bookworm cli-nightly" >> "$TMP/sources.list"
fi

APT_OPTS=(
    -o Dir::Etc::SourceList="$TMP/sources.list"
    -o Dir::Etc::SourceParts="$TMP/sources.list.d"
    -o Dir::Etc::Preferences="$TMP/preferences"
    -o Dir::Etc::PreferencesParts="$TMP/preferences.d"
    -o Dir::State::Lists="$TMP/lists"
    -o Dir::State::Status=/dev/null
    -o Dir::Cache="$TMP/cache"
    -o APT::Architecture=amd64
    -o Debug::NoLocking=1
)

echo "Checking packages for $CODENAME (OpenSIPS $OPENSIPS_RELEASE)..."

if ! apt-get "${APT_OPTS[@]}" -qq update 2>"$TMP/update.err"; then
    echo "apt-get update failed:" >&2
    cat "$TMP/update.err" >&2
    exit 2
fi

missing=0

check() {
    local pkg=$1 where=$2 candidate
    candidate=$(apt-cache "${APT_OPTS[@]}" policy "$pkg" 2>/dev/null | awk '/Candidate:/ {print $2}')
    if [ -z "$candidate" ] || [ "$candidate" = "(none)" ]; then
        printf '  %-30s %-10s MISSING\n' "$pkg" "$where"
        missing=$((missing + 1))
    else
        printf '  %-30s %-10s %s\n' "$pkg" "$where" "$candidate"
    fi
}

echo
for pkg in $HOST_PACKAGES; do
    check "$pkg" host
done
for pkg in $CONTAINER_PACKAGES; do
    check "$pkg" container
done
echo

if [ $missing -gt 0 ]; then
    echo "$missing package(s) missing for $CODENAME"
    exit 1
fi

echo "All packages available for $CODENAME"
