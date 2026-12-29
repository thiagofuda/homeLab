# Samba

Fawkes serves one read/write file share named **Compartilhado**. It accepts
authenticated SMB2 and SMB3 connections on TCP port `445` at the configured
LAN IPv4 address. Samba accepts clients from `192.168.2.0/24`. Files are stored
in `/opt/homelab/data/samba/shared` and written with UID and GID `1000`. Keep
TCP port `445` free of router forwards.
[Samba configuration reference](https://www.samba.org/samba/docs/current/man-html/smb.conf.5.html)

## Provision

On Fawkes, confirm its active address with `ip -brief -4 address` and
check that nothing else is listening on port `445` on that address with
`sudo ss -lntp 'sport = :445'`.

```bash
sudo install -d -m 0700 /opt/homelab/data /opt/homelab/data/samba
sudo install -d -m 0770 -o 1000 -g 1000 /opt/homelab/data/samba/shared
cd /opt/homelab/repository/servers/fawkes/samba
(umask 077; cp -n .env.example .env)
chmod 600 .env
```

Set `FAWKES_LAN_IP` to the Fawkes IPv4 address in `192.168.2.0/24`. Set
`SAMBA_USER` and `SAMBA_PASSWORD` in the same `.env`.
Use a username starting with a lowercase letter and consisting of lowercase
letters, digits, underscores, or hyphens. Set a unique, single-line password.
Use single quotes in `.env` to keep characters such as `$` and `#` literal.
Keep `.env` private and store shared files in the data directory outside the
checkout. Change credentials in `.env` and rerun `docker compose up -d` to
apply them.

If an earlier deployment stored files directly under `/opt/homelab/data/samba`,
stop that service and copy the files you want to share into the new `shared`
directory before starting this version. Preserve the original files until you
verify the copy.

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
Create a test file in the share, reopen it to verify its contents, then delete
it. If the path does not open, use PowerShell to check TCP connectivity.

```powershell
Test-NetConnection -ComputerName 192.0.2.10 -Port 445
```

## Access from Linux

In a file manager that supports SMB, enter
`smb://192.0.2.10/Compartilhado`. On the command line, install `smbclient`
using your distribution's package manager and run the following command.
Replace the example address and `your-samba-user`. Enter the password when
prompted.

```bash
smbclient //192.0.2.10/Compartilhado -p 445 -U your-samba-user
```

Use `put`, `get`, and `del` at the `smbclient` prompt to verify that you can
write, read, and delete a small test file. To validate anonymous access is
blocked, run the following command from the LAN and expect access to be denied.

```bash
smbclient //192.0.2.10/Compartilhado -p 445 -N -U '%' -c ls
```

From a routed network outside `192.168.2.0/24`, an SMB session to the share
should also be rejected, even with valid credentials.
