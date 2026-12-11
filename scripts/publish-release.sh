#!/bin/sh
# Copia una release de la CLI desde axyom-engine (privado) a las releases de este kit
# (público), que es de donde descarga install.sh. Lo ejecuta una persona del equipo con `gh`
# autenticado y acceso a los dos repos. Comprueba los sha256 antes de subir.
#
#   scripts/publish-release.sh 0.1.0
set -eu

version="${1:?usage: scripts/publish-release.sh <version>}"
tag="axyom-v$version"
kit="$(cd "$(dirname "$0")/.." && pwd)"
[ "$(cat "$kit/VERSION")" = "$version" ] ||
  { echo "VERSION says $(cat "$kit/VERSION"), not $version: update it first" >&2; exit 1; }

dist="$(mktemp -d)"
trap 'rm -rf "$dist"' EXIT
gh release download "$tag" -R axyom-hq/axyom-engine -p 'axyom-*-linux.tar.gz*' -D "$dist"
(cd "$dist" && sha256sum -c ./*.sha256)
for arch in x86_64 aarch64; do
  test -f "$dist/axyom-$version-$arch-linux.tar.gz" || { echo "missing $arch" >&2; exit 1; }
done
gh release create "$tag" -R axyom-hq/axyom-agent-kit --title "axyom $version" \
  --notes "Static Linux builds of the axyom CLI (x86_64, aarch64). Install with ./install.sh." \
  "$dist"/*
