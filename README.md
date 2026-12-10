
# Sylk Suite installer

 - By AG Projects http://ag-projects.com
 - Project homepage https://github.com/AGProjects/sylk-suite

```
curl -L https://sylkserver.com/suite -o sylk.py; sudo python3 sylk.py
```

Use this installer to self-host a SIP/WEBRTC server under your own domain.

 - Zero configuration with DNS zone and end users account enrollment
 - Rich media exchange including audio, video, text chat, file transfers
 - OpenPGP encryption and offline storage for messages and files
 - Multi-party conferencing for all media
 - Data synchronization between multiple devices
 - All open source, no backdoors


# Requirements

 - Debian Trixie OS (Bookworm still supported) or Ubuntu 26.04 (Resolute)
 - Publicly reachable server or behind NAT using port forwarding
 

# Ingredients

 - OpenSIPS https://opensips.org
 - OpenXCAP https://openxcap.org
 - SylkServer https://sylkserver.com
 - Janus https://janus.conf.meetecho.com
 - MediaProxy http://mediaproxy.ag-projects.com
 - MSRP Relay https://msrprelay.org
 - SIP Thor Managed DNS https://mdns.sipthor.net
 - Mobile Android app (Sylk Mobile) https://play.google.com/store/apps/details?id=com.agprojects.sylk
 - Mobile iOS app (Sylk Mobile) https://apps.apple.com/us/app/id1489960733


# Settings and credentials

The installer keeps everything needed to reproduce an installation in
~/.sylksuite of the user who runs it (with sudo), outside /opt/sylk-suite:

 - setup.json, docker.env: installation settings
 - dns_management.json: Managed DNS credentials
 - certbot/: Let's Encrypt account and certificates
 - logs/install/: installation logs
 - logs/sylkserver/, logs/janus/, logs/nginx/: runtime logs of the containers

Back up this folder. /opt/sylk-suite can be removed and replaced by a new
version, running the installer again restores the same setup. Settings from
older installers (/opt/sylk-suite/logs, /opt/sylk-suite/certbot,
/var/log/sylk-suite) are copied there by the next run if the folder does
not exist yet.


# Uninstall

Running the install script with --show-installed will display all installed
software. Use the purge command to remove the software.
