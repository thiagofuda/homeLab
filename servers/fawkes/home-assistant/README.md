# Home Assistant Container

Home Assistant uses the host network for LAN discovery and listens on TCP
port `8123`. Its configuration, accounts, and local database are stored in
`/opt/homelab/data/home-assistant`. The container uses the timezone
`America/Sao_Paulo` and has up to 60 seconds to shut down.
[Home Assistant Container installation](https://www.home-assistant.io/installation/linux/)

## Restrict access to the home network

With host networking, the web listener is on the host itself. Before starting
the container, restrict inbound TCP port `8123` to your trusted LAN in the host
firewall. Keep the port free of router forwards and public reverse proxies.
If Fawkes has IPv6 enabled, restrict IPv6 access as well.

Check for an existing listener with `sudo ss -lntp 'sport = :8123'`.
If UFW is already active and manages both IPv4 and IPv6, the example below
allows only the specified IPv4 subnet. Replace `192.0.2.0/24` with your
trusted LAN subnet. With another firewall, apply the equivalent policy for
this port. Review existing rules and add these rules once.

```bash
sudo ufw status numbered
sudo ufw insert 1 deny 8123/tcp
sudo ufw insert 1 allow from 192.0.2.0/24 to any port 8123 proto tcp
```

## Deploy and complete onboarding

Run the following commands on Fawkes. Use the service directory for all
subsequent Compose commands.

```bash
sudo install -d -m 0700 /opt/homelab/data /opt/homelab/backups \
  /opt/homelab/data/home-assistant /opt/homelab/backups/home-assistant
cd /opt/homelab/repository/servers/fawkes/home-assistant
cp -n .env.example .env
docker compose config --quiet
docker compose pull
docker compose up -d
```

From a trusted LAN device, open `http://192.0.2.10:8123`, substituting the
Fawkes LAN address. Create the owner account and select `America/Sao_Paulo`
during onboarding so Home Assistant uses it for scheduling. Review discovered
devices under **Settings → Devices & services** and set up only the
integrations you plan to use. [Onboarding guide](https://www.home-assistant.io/getting-started/onboarding/)

## Validate

```bash
docker compose ps
docker compose logs --tail=50 home-assistant
sudo ss -lntp 'sport = :8123'
```

Confirm that the setup or login page loads from the trusted LAN and that
port `8123` is blocked from guest or other untrusted networks. If you have
compatible devices on the same LAN, confirm they appear under **Discovered**.
After onboarding, run `docker compose restart home-assistant` and confirm the
owner account and any configured devices persist.

## Back up

Stop Home Assistant before copying `/config` to capture a consistent SQLite
database and the hidden configuration files. Keep the archive private.

```bash
(
  docker compose stop home-assistant || exit
  trap 'docker compose start home-assistant' EXIT
  sudo sh -c '
    umask 077
    archive="/opt/homelab/backups/home-assistant/$(date -u +%Y%m%dT%H%M%SZ).tar.gz"
    tar -czf "$archive" -C /opt/homelab/data home-assistant &&
      tar -tzf "$archive" >/dev/null &&
      printf "%s\n" "$archive"
  '
)
```

The backup command restarts Home Assistant even if archiving fails. Keep the
successful archive and the current image reference together for recovery.

## Update

Review the [release notes](https://www.home-assistant.io/blog/categories/release-notes/),
make a backup, and update the pinned image reference in `compose.yaml`. Then
pull and recreate the service. Repeat the validation checks after startup.

```bash
docker compose config --quiet
docker compose pull
docker compose up -d
docker compose logs --tail=50 home-assistant
```

If an update fails after migrating the database, stop the container and restore
the pre-update archive to the data directory using the previous image
reference. Move the failed version's data directory aside before extracting the
archive so it remains available for recovery.
