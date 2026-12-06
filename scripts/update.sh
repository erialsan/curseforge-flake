#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d .curseforge-update.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT

curl --fail --location --silent --show-error \
  https://curseforge.overwolf.com/downloads/curseforge-latest-linux.deb \
  --output "$tmp/curseforge.deb"

if [[ $(dpkg-deb --field "$tmp/curseforge.deb" Package) != curseforge ||
      $(dpkg-deb --field "$tmp/curseforge.deb" Architecture) != amd64 ]]; then
  printf 'Expected a CurseForge amd64 Debian package.\n' >&2
  exit 1
fi

version=$(dpkg-deb --field "$tmp/curseforge.deb" Version)
hash=$(nix hash file "$tmp/curseforge.deb")
printf '{\n  "version": "%s",\n  "hash": "%s"\n}\n' "$version" "$hash" > "$tmp/source.json"
mv -- "$tmp/source.json" source.json
printf 'CurseForge %s\n' "$version"
