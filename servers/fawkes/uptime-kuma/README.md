# Uptime Kuma

Uptime Kuma stores its SQLite database in `/opt/homelab/data/uptime-kuma`.
The slim image is intended here for HTTP, TCP, and DNS monitoring.
[Uptime Kuma image tags](https://github.com/louislam/uptime-kuma/wiki/Docker-Tags)

## Deploy

On Fawkes, check that TCP port `3001` is available with
`sudo ss -lntp 'sport = :3001'`. Use Docker Engine 28.0.0 or later, which
isolates ports published on loopback from other hosts on the same network.
[Docker port publishing](https://docs.docker.com/engine/network/port-publishing/)

```bash
sudo install -d -m 0700 /opt/homelab/data /opt/homelab/data/uptime-kuma
cd /opt/homelab/repository/servers/fawkes/uptime-kuma
cp -n .env.example .env
docker compose config --quiet
docker compose pull
docker compose up -d
docker compose ps
docker compose port uptime-kuma 3001
curl --fail --silent --show-error --location --output /dev/null \
  --retry 8 --retry-all-errors --retry-delay 2 --max-time 5 http://127.0.0.1:3001/
```

Expect the published address to be `127.0.0.1:3001`. From a workstation, replace
`your-user@fawkes` with the usual SSH destination and open a tunnel.

```bash
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:3001:127.0.0.1:3001 your-user@fawkes
```

Open `http://127.0.0.1:3001` in the workstation browser and create the admin
account. For a first monitor, use **DNS** and set its resolver to the Fawkes LAN
IPv4 address, port `53`, with `example.org` as an A-record query. Confirm that
the monitor turns **Up**. From the same workstation, a direct connection to
port `3001` on the Fawkes LAN address should fail. To check persistence, run
`docker compose up -d --force-recreate` on Fawkes and verify that the account
and monitor still exist.
