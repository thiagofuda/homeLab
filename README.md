# homeLab
 
Configurations and notes for a personal lab environment.

## Servers

### Dumbledore

Runs InfraLab on Ubuntu with Docker Compose and Nginx. A systemd timer handles
Let's Encrypt certificate renewal.

- [Dumbledore configuration and notes](servers/dumbledore/README.md)

### Fawkes

Residential server running Ubuntu 24.04 LTS. Applications are managed with Docker Compose, one project per service.

- [Fawkes deployment and validation guide](servers/fawkes/README.md)

## Repository structure

```text
servers/
├── dumbledore/
│   ├── nginx/
│   ├── systemd/
│   └── README.md
└── fawkes/
    ├── adguard-home/
    │   ├── .env.example
    │   └── compose.yaml
    └── README.md
```

## Technologies

- Linux
- Docker and Docker Compose
- Nginx
- Let's Encrypt
- GitHub Actions
- Shell scripts

## Public repository

Use placeholders for private addresses, usernames, and endpoints in examples.
Keep real values in local configuration or deployment secrets. Keep credentials,
local network details, application data, backups, and unredacted logs out of
commits, issues, and pull requests. Review staged changes before committing and
use your GitHub `noreply` address for commit metadata.
[GitHub commit email settings](https://docs.github.com/en/account-and-profile/how-tos/email-preferences/setting-your-commit-email-address)
