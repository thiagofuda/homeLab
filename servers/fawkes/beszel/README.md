# Beszel

The Hub stores accounts and historical metrics in `/opt/homelab/data/beszel/hub`.
The Agent keeps its state in `/opt/homelab/data/beszel/agent` and uses host
networking to measure the Fawkes network interfaces. The Hub talks to the local
Agent over a Unix socket. TCP `8090` on the configured LAN IPv4 is the only
published port. Keep it on the trusted LAN without router forwarding or a public
reverse proxy. [Beszel Agent installation](https://beszel.dev/guide/agent-installation)

## Provision

On Fawkes, find its active LAN IPv4 with `ip -brief -4 address` and check
port `8090` with `sudo ss -lntp 'sport = :8090'`. This stack uses the
standard rootful Docker socket at `/var/run/docker.sock`.

```bash
sudo install -d -m 0700 /opt/homelab/data /opt/homelab/data/beszel \
  /opt/homelab/data/beszel/hub /opt/homelab/data/beszel/agent \
  /opt/homelab/data/beszel/agent-socket
sudo install -d -m 0700 -o root -g root /opt/homelab/data/beszel/docker-proxy
cd /opt/homelab/repository/servers/fawkes/beszel
(umask 077; cp -n .env.example .env)
```

Set `FAWKES_LAN_IP` in `.env`. Start the Hub first.

```bash
docker compose config --quiet
docker compose pull
docker compose up -d beszel
```

From the LAN, open `http://192.0.2.10:8090` with the Fawkes address in
place of the example. Create the administrator account, choose **Add System**,
set the name to `Fawkes`, and enter `/beszel_socket/beszel.sock` as **Host / IP**.
Copy the displayed public key into `BESZEL_KEY` in `.env` and save the
system. This setup authenticates the Hub to the Agent over the local socket
with that key. Start the Agent and proxy.

```bash
docker compose up -d
docker compose ps
docker compose port beszel 8090
docker compose logs --tail=30 beszel-agent docker-proxy
```

## Validate

Confirm that Fawkes shows **Up**, then check CPU, memory, disk usage and I/O,
network traffic, and Docker container metrics after a few collection intervals.
Disk usage is measured on the filesystem backing the Agent's data directory.
The temperature chart appears when Linux exposes usable sensors through
`/sys/class/hwmon` or `/sys/class/thermal`. If it is absent, check those paths
on the host. This setup runs without extra device access for drive SMART data.
[Beszel environment variables](https://beszel.dev/guide/environment-variables)

The HAProxy container alone mounts the raw Docker socket. It has no network
interface beyond loopback and listens on a separate Unix socket mounted
read-only by the Agent. Its allowlist accepts GET requests for Docker version,
host info, the container list, and one-shot container stats. Container inspect,
container logs, and write methods are denied. The proxy is still trusted
because it can reach the raw socket.
[Beszel guidance on Docker socket proxies](https://beszel.dev/guide/environment-variables#docker-host)

On Fawkes, the first command below should return `200` and the second
should return `403`.

```bash
sudo curl --silent --show-error --output /dev/null --write-out '%{http_code}\n' \
  --unix-socket /opt/homelab/data/beszel/docker-proxy/docker.sock http://localhost/containers/json
sudo curl --silent --show-error --output /dev/null --write-out '%{http_code}\n' \
  --unix-socket /opt/homelab/data/beszel/docker-proxy/docker.sock \
  http://localhost/containers/000000000000/json
```
