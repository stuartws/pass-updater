#!/usr/bin/env bash
set -euo pipefail

wasrunning=""
filename=""

cleanup() {
    if [[ -n "${wasrunning:-}" ]]; then
        # Restart proton-pass if it was stopped during this run
        proton-pass > /dev/null 2>&1 & disown
    fi
    rm -f /tmp/protonpass_version.json "/tmp/${filename:-}"
}
trap cleanup EXIT

# Get Proton's JSON file which contains version information
json_url="https://proton.me/download/PassDesktop/linux/x64/version.json"
printf '%s\n' "Downloading $json_url"
curl -fsSLo /tmp/protonpass_version.json "$json_url" || {
    printf '\n%s\n' "Error: Failed to download version info from $json_url" >&2
    exit 1
}

# Extract URL, checksum, version, and release date from the JSON contents
rpm_url="$(jq -r '[.Releases[] | select(.CategoryName=="Stable")][0].File[] | select(.Url | endswith(".rpm")).Url' /tmp/protonpass_version.json)"
if [[ -z "$rpm_url" ]]; then
    printf '\n%s\n' "Error: Could not find RPM download URL in version info" >&2
    exit 1
fi
expected_checksum="$(jq -r '[.Releases[] | select(.CategoryName=="Stable")][0].File[] | select(.Url | endswith(".rpm")).Sha512CheckSum' /tmp/protonpass_version.json)"
version="$(jq -r '[.Releases[] | select(.CategoryName=="Stable")][0].Version' /tmp/protonpass_version.json)"
releasedate="$(jq -r '[.Releases[] | select(.CategoryName=="Stable")][0].ReleaseDate' /tmp/protonpass_version.json)"
filename="${rpm_url##*/}"

installed="$(rpm -q --queryformat '%{version}' proton-pass 2>/dev/null || true)"
if [[ "$installed" = "$version" ]]; then
    printf '\n%s\n' "Proton Pass is already at the latest version (v$version). Nothing to do."
    exit 0
fi

# Download the RPM file
printf '%s\n' "Downloading $filename"
curl -fsSLo "/tmp/$filename" "$rpm_url" || {
    printf '\n%s\n' "Error: Failed to download $filename from $rpm_url" >&2
    exit 1
}

# Compare the RPM file against its hash, then install it
actual_checksum="$(sha512sum /tmp/$filename | awk '{print $1}')"
if [[ "$expected_checksum" != "$actual_checksum" ]]; then
    printf '\n%s\n' "Checksum comparison failed - could not install." >&2
    exit 1
fi

# Stop Proton Pass if it's running
if pidof Proton\ Pass > /dev/null; then
    pkill -9 -f Proton\ Pass || {
        printf '\n%s\n' "Error: Failed to stop Proton Pass process" >&2
        exit 1
    }
    wasrunning=1
fi

printf '%s\n' "Installing $filename"
sudo dnf -y install "/tmp/$filename" && printf '\n%s\n' "Installed Proton Pass v$version released $(date -d $releasedate +%Y-%m-%d)."
