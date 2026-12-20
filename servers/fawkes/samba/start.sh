#!/bin/sh
set -eu

# Valida o usuário antes de criar a conta local e atualizar a senha SMB.
case "$SAMBA_USER" in
    [!a-z]* | *[!a-z0-9_-]* | '')
        printf '%s\n' 'SAMBA_USER must start with a lowercase letter and use letters, digits, underscores, or hyphens.' >&2
        exit 1
        ;;
esac
case "$SAMBA_PASSWORD" in
    *'
'*)
        printf '%s\n' 'SAMBA_PASSWORD must fit on one line.' >&2
        exit 1
        ;;
esac

if ! id "$SAMBA_USER" >/dev/null 2>&1; then
    adduser -D -H -s /sbin/nologin -u 1000 "$SAMBA_USER"
fi

if [ "$(id -u "$SAMBA_USER")" != 1000 ] || [ "$(id -g "$SAMBA_USER")" != 1000 ]; then
    printf '%s\n' 'The Samba account must have UID and GID 1000.' >&2
    exit 1
fi

mkdir -p /run/samba
printf '%s\n%s\n' "$SAMBA_PASSWORD" "$SAMBA_PASSWORD" | smbpasswd -s -a "$SAMBA_USER"
unset SAMBA_PASSWORD
exec smbd --foreground --no-process-group --debug-stdout
