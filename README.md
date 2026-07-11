# Proton Pass Updater

A simple shell script to install or update [Proton Pass](https://proton.me/pass) on Linux (RPM-based distributions).

## What it does

1. Fetches the latest stable release information from Proton's servers
2. Exits early if the latest version is already installed
3. Downloads the latest `.rpm` package
4. Verifies the download against its SHA-512 checksum
5. Stops Proton Pass if it is currently running
6. Installs the package via `dnf`
7. Cleans up temporary files
8. Restarts Proton Pass if it was running before the update

## Requirements

- An RPM-based Linux distribution (e.g. Fedora, RHEL, CentOS)
- `bash`, `curl`, `jq`, `sha512sum` (part of `coreutils`), and `dnf` available on your system
- `sudo` privileges for package installation

## Usage

Make the script executable, then run it:

```bash
chmod +x pass-updater.sh
./pass-updater.sh
```

Consider linking the script to a directory on your $PATH:

```bash
ln -s $(realpath ./pass-updater.sh) ~/.local/bin/pass-updater
```

## Notes

- The script works for both fresh installs and updates.
- The script targets the **x64** Linux build of Proton Pass. If you are on a different architecture, update `json_url` in the script accordingly.
- The installer will abort and print an error if checksum verification fails, leaving your existing installation untouched.
