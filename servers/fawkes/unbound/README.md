# Unbound

Unbound resolves queries recursively using its built-in root hints, validates
DNSSEC, and caches answers in memory. Its DNSSEC root trust anchor is updated
in `/opt/homelab/data/unbound` and survives container recreation. The cache
starts empty after a restart. The bridge permits outbound IPv4 on UDP and TCP
port `53` to authoritative servers. Unbound listens on port `5335` on the
bridge, with no host port mapping.
[Unbound configuration manual](https://unbound.docs.nlnetlabs.nl/en/latest/manpages/unbound.conf.html)

## Deploy

On Fawkes, check `ip -4 route` and existing Docker network subnets before
creating the dedicated bridge. Use `172.30.53.0/29` only if it is available.
If it overlaps an existing network, choose a free subnet and update the bridge
command, the static IP in `compose.yaml`, the ACL in `unbound.conf`, and the
example upstream below together. Create the bridge once.

```bash
docker network create --driver bridge --subnet 172.30.53.0/29 fawkes-dns
sudo install -d -m 0700 /opt/homelab/data
sudo install -d -m 0700 -o 1000 -g 1000 /opt/homelab/data/unbound
cd /opt/homelab/repository/servers/fawkes/unbound
cp -n .env.example .env
docker compose config --quiet
docker compose pull
```

Before the first start, copy the image's root trust anchor from a stopped
container if the state directory has no anchor.
[Unbound container image](https://hub.docker.com/r/madnuttah/unbound/tags)

```bash
if ! sudo test -s /opt/homelab/data/unbound/root.key; then
  (
    anchor_dir=$(mktemp -d) || exit
    trap 'rm -rf -- "$anchor_dir"' EXIT
    docker compose create unbound &&
      docker compose cp unbound:/usr/local/unbound/iana.d/root.key "$anchor_dir/root.key" &&
      sudo install -m 0600 -o 1000 -g 1000 "$anchor_dir/root.key" /opt/homelab/data/unbound/root.key
  )
fi
```

After the anchor is in place, check the configuration and start the resolver.

```bash
docker compose run --rm --no-deps \
  --entrypoint /usr/local/unbound/unbound.d/sbin/unbound-checkconf \
  unbound /usr/local/unbound/unbound.conf
docker compose up -d
docker compose ps
docker compose logs --tail=30 unbound
```

## Validate before changing AdGuard Home

From Fawkes, use `dig` (provided by `dnsutils` on Ubuntu) to query the
container's private address. The first query should return `NOERROR` with
the `ad` flag, the TCP query should return an A record, and the deliberately
broken DNSSEC domain should return `SERVFAIL`. A query from the LAN to port
`5335` on the Fawkes LAN address should fail.

```bash
dig @172.30.53.2 -p 5335 cloudflare.com A +dnssec +adflag +time=5 +tries=1
dig @172.30.53.2 -p 5335 example.org A +tcp +time=5 +tries=1
dig @172.30.53.2 -p 5335 dnssec-failed.org A +dnssec +time=5 +tries=1
```

## Integrate AdGuard Home manually

1. In the AdGuard Home dashboard, save a local copy of **Upstream DNS servers**
   and **Fallback DNS servers**. Schedule a brief DNS interruption while
   attaching AdGuard Home to the bridge. The Compose override uses the existing
   AdGuard Home project and bind mounts.

   ```bash
   cd /opt/homelab/repository/servers/fawkes/adguard-home
   docker compose -f compose.yaml -f compose.unbound.yaml config --quiet
   docker compose -f compose.yaml -f compose.unbound.yaml up -d
   ```

2. In **Settings → DNS settings**, enter `172.30.53.2:5335` in **Upstream DNS
   servers** and use **Test upstreams** before saving. This numeric address
   requires no bootstrap DNS. For all queries to use Unbound, use it as the
   sole upstream and clear the fallback list after recording it. Keep the host
   resolver independent and let Unbound query authoritative servers directly.
3. From a LAN client, repeat the UDP and TCP DNS checks in the
   [Fawkes guide](../README.md#validate-the-deployment). Query
   `dnssec-failed.org` through AdGuard Home and expect `SERVFAIL`.
   Use both Compose files for future AdGuard Home redeployments while this
   upstream is active.

## Roll back the upstream

In the AdGuard Home dashboard, restore the saved upstream and fallback lists,
then test and save. Verify DNS from a LAN client before detaching the shared
network. From the AdGuard Home directory run `docker compose -f compose.yaml
up -d` and repeat the LAN test. You can then stop Unbound with
`docker compose stop` in its service directory and retain its trust anchor.
