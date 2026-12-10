#!/bin/bash
#
# Check that every Debian package Sylk Suite installs is available in the
# repositories install.py uses, without touching the host's APT setup.
#
# Usage: scripts/check-packages.sh [codename]
#
# The codename defaults to the one install.py picks: the host's own codename
# on Ubuntu (e.g. resolute), trixie on Debian trixie and bookworm elsewhere.
# Debian codenames (bookworm, trixie, forky, sid) check the Debian
# repositories, any other codename the Ubuntu ones. The container packages
# always come from Debian trixie, so they are only checked for Debian
# codenames. Run it before install.py on a new host, or after uploading
# packages to see what is still missing.

set -u

OPENSIPS_RELEASE="3.6-releases"

if [ $# -ge 1 ]; then
    CODENAME="$1"
else
    OS_ID=$(. /etc/os-release 2>/dev/null; echo "${ID:-}")
    OS_CODENAME=$(. /etc/os-release 2>/dev/null; echo "${VERSION_CODENAME:-}")
    if [ "$OS_ID" = ubuntu ] && [ -n "$OS_CODENAME" ]; then
        CODENAME=$OS_CODENAME
    elif [ "$OS_CODENAME" = trixie ]; then
        CODENAME=trixie
    else
        CODENAME=bookworm
    fi
fi

case "$CODENAME" in
    bookworm|trixie|forky|sid) DISTRO=debian ;;
    *) DISTRO=ubuntu ;;
esac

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

if [ "$DISTRO" = debian ]; then
    ARCHIVE="http://deb.debian.org/debian $CODENAME main"
    ARCHIVE_KEYRING=/usr/share/keyrings/debian-archive-keyring.gpg
    AGP_COMPONENTS="main contrib"
else
    ARCHIVE="http://archive.ubuntu.com/ubuntu $CODENAME main universe"
    ARCHIVE_KEYRING=/usr/share/keyrings/ubuntu-archive-keyring.gpg
    AGP_COMPONENTS="main"
    # the containers are Debian trixie whatever the host is
    CONTAINER_PACKAGES=""
fi
if [ -r "$ARCHIVE_KEYRING" ]; then
    ARCHIVE_OPTS="signed-by=$ARCHIVE_KEYRING"
else
    ARCHIVE_OPTS="trusted=yes"
fi

cat > "$TMP/sources.list" <<SOURCES
deb [$ARCHIVE_OPTS] $ARCHIVE
deb [signed-by=$TMP/agp-debian-key.gpg] https://packages.ag-projects.com/$DISTRO $CODENAME $AGP_COMPONENTS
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

echo "Checking packages for $DISTRO $CODENAME (OpenSIPS $OPENSIPS_RELEASE)..."
[ -z "$CONTAINER_PACKAGES" ] && echo "Container packages are not checked: run $0 trixie for those"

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
