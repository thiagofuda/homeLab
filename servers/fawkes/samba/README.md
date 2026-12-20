# Samba

Fawkes serves one read/write file share named **Compartilhado**. It accepts
authenticated SMB2 and SMB3 connections on TCP port `445` at the configured
LAN IPv4 address. Files are stored in `/opt/homelab/data/samba` and written
with UID and GID `1000`. Use this share on a trusted home network and keep
TCP port `445` free of router forwards.
[Samba configuration reference](https://www.samba.org/samba/docs/current/man-html/smb.conf.5.html)

## Provision

On Fawkes, confirm its active address with `ip -brief -4 address` and
check that nothing else is listening on port `445` on that address with
`sudo ss -lntp 'sport = :445'`.

```bash
sudo install -d -m 0700 /opt/homelab/data
sudo install -d -m 0770 -o 1000 -g 1000 /opt/homelab/data/samba
cd /opt/homelab/repository/servers/fawkes/samba
(umask 077; cp -n .env.example .env)
chmod 600 .env
```

Set `FAWKES_LAN_IP`, `SAMBA_USER`, and `SAMBA_PASSWORD` in `.env`.
Use a username starting with a lowercase letter and consisting of lowercase
letters, digits, underscores, or hyphens. Set a unique, single-line password.
Use single quotes in `.env` to keep characters such as `$` and `#` literal.
Keep `.env` private and store shared files in the data directory outside the
checkout. Change credentials in `.env` and rerun `docker compose up -d` to
apply them.

```bash
docker compose config --quiet
docker compose pull
docker compose up -d
docker compose ps
docker compose port samba 445
```

The published address should match the configured Fawkes IPv4 and port
`445`. If the service fails to start, check `docker compose logs --tail=50 samba`.

## Access from Windows

Open File Explorer and enter `\\192.0.2.10\Compartilhado` in the address bar,
replacing the example address with the Fawkes LAN IPv4. Enter the Samba
username and password from the local `.env` when prompted. To make the share
persistent, use **This PC → Map network drive** with the same path.

## Access from Linux

In a file manager that supports SMB, enter
`smb://192.0.2.10/Compartilhado`. On the command line, install `smbclient`
using your distribution's package manager and run the following command.
Replace the example address and `your-samba-user`. Enter the password when
prompted.

```bash
smbclient //192.0.2.10/Compartilhado -p 445 -U your-samba-user
```

Verify that you can create, read, and delete a test file. An attempt to access
the share without credentials should be rejected.
