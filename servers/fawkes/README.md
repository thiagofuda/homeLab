# Fawkes

Fawkes is an always-on Ubuntu 24.04 LTS server for the home network. Each
application has its own Docker Compose project. The first service is AdGuard
Home, an optional DNS resolver for LAN clients. The router remains the network
gateway and retains its existing DNS and DHCP settings.

- [Uptime Kuma deployment and validation](uptime-kuma/README.md)
- [Unbound deployment, validation, and AdGuard Home integration](unbound/README.md)
- [Home Assistant deployment, backup, and updates](home-assistant/README.md)

| Host path | Purpose |
| --- | --- |
| `/opt/homelab/repository` | Git checkout |
| `/opt/homelab/data` | Persistent application data |
| `/opt/homelab/backups` | Local backup archives |

## Prepare the host

Connect to Fawkes over SSH with an account that can use Docker and `sudo`.
Check the active IPv4 address, the resolver, and the current port bindings.

```bash
docker compose version
ip -brief -4 address
systemctl is-active systemd-resolved
sudo ss -lntup '( sport = :53 or sport = :3000 )'
```

On the active LAN address, port `53` must be free for UDP and TCP, and port
`3000` must be free for TCP.
The `systemd-resolved` listeners on `127.0.0.53` and `127.0.0.54` can coexist with
the LAN binding. Keep `systemd-resolved` and `/etc/resolv.conf` in their existing
configuration. [Ubuntu systemd-resolved manual](https://manpages.ubuntu.com/manpages/noble/man8/systemd-resolved.8.html)

Create the checkout and the private directories for the service. Replace `OWNER`
and `REPOSITORY` with the actual GitHub owner and repository name. If the
checkout already exists, use the revision that contains this deployment.

```bash
sudo install -d -m 0755 /opt/homelab
sudo install -d -m 0750 -o "$(id -un)" -g "$(id -gn)" /opt/homelab/repository
git clone https://github.com/OWNER/REPOSITORY.git /opt/homelab/repository
sudo install -d -m 0700 /opt/homelab/data /opt/homelab/backups \
  /opt/homelab/data/adguard-home /opt/homelab/data/adguard-home/conf \
  /opt/homelab/data/adguard-home/work /opt/homelab/backups/adguard-home
```

## Deploy AdGuard Home

Run all `docker compose` commands from the service directory. Copy the template
on first deployment.

```bash
cd /opt/homelab/repository/servers/fawkes/adguard-home
cp -n .env.example .env
```

Set `FAWKES_LAN_IP` in `.env` to the server's active LAN IPv4 address and set `TZ`
if you prefer local timestamps. Use a stable address so the DNS binding survives
a reboot. If the address changes when moving to Ethernet, update `.env`, run
`docker compose up -d`, and use the new address for the dashboard and DNS tests.

```bash
docker compose config --quiet
docker compose pull
docker compose up -d
```

Compose uses the official AdGuard Home `v1.0.2` image pinned by digest, restarts
the service unless it was stopped manually, and keeps up to three Docker log
files of 10 MB each. AdGuard Home stores its settings and query data in the two
bind mounts. Query log retention is managed in AdGuard Home.
[Official image](https://hub.docker.com/layers/adguard/adguardhome/v1.0.2/images/sha256-f44c2b346e95d6e52441c24cc3acdebeae1ac2ffefcad88ad8904e4e6216e218)

From a computer on your home network, open `http://192.0.2.10:3000` in a browser,
replacing the example address with the value of `FAWKES_LAN_IP`. In the setup
wizard, select **All interfaces** for both listeners inside the container. Set the
web interface port to `3000` and the DNS port to `53`.
Create a strong admin password in the wizard and keep DHCP disabled in AdGuard
Home. Use the default upstream resolvers for the initial test. The dashboard
uses HTTP, so access it from a trusted network. Keep ports `53` and `3000` free
of WAN port forwards. [AdGuard Home setup guide](https://github.com/AdguardTeam/AdGuardHome/wiki/Getting-Started)

## Validate the deployment

On Fawkes, confirm the container is running, the port mappings match `.env`, and
the host resolver is still active and resolving names.

```bash
docker compose ps
docker compose logs --tail=50 adguard-home
docker compose port --protocol udp adguard-home 53
docker compose port --protocol tcp adguard-home 53
docker compose port adguard-home 3000
systemctl is-active systemd-resolved
resolvectl query example.org
```

All three mappings should show the configured LAN IPv4 address, with port `53`
for DNS and `3000` for the dashboard. Verify the dashboard in your browser. From
a LAN client with `dig`, replace the example address with `FAWKES_LAN_IP` and
query Fawkes over UDP and TCP. [IPv4 addresses for documentation](https://www.rfc-editor.org/rfc/rfc5737.html)

```bash
dig @192.0.2.10 example.org A +notcp +ignore +time=2 +tries=1
dig @192.0.2.10 example.org A +tcp +time=2 +tries=1
```

Expect `NOERROR` and an A record in both responses. Confirm the lookups in the
AdGuard Home query log. To check filtering, add `||example.org^` as a temporary
custom rule, repeat one lookup, confirm the query log marks it as blocked, and
remove the rule. After `docker compose up -d --force-recreate`, verify the existing
admin login and DNS resolution again to confirm the configuration persisted.

## Back up AdGuard Home

Stop the service while archiving its configuration and working data. This briefly
interrupts DNS for clients using Fawkes. Start the service again even if the
archive command fails.

```bash
docker compose stop adguard-home && sudo sh -c '
  umask 077
  archive="/opt/homelab/backups/adguard-home/$(date -u +%Y%m%dT%H%M%SZ).tar.gz"
  tar -czf "$archive" -C /opt/homelab/data adguard-home
'
docker compose up -d
```

The archive includes the admin password hash and may include DNS query history.
Keep archives and local `.env` files outside version control.
