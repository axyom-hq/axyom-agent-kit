#!/bin/sh
# Installs the Axyom CLI (`axyom`) on Linux, for an agent or a person. It only installs the
# binary: you connect afterwards with `axyom login`, inside this folder.
#
#   ./install.sh
#
# What it does:
#   1. downloads the static `axyom` binary for this machine from the kit's releases,
#   2. checks its sha256 (on mismatch nothing is installed),
#   3. installs it in ~/.local/bin (or AXYOM_BIN_DIR) and tells you what comes next.
#
# This script never asks for, reads or stores a token.
#
# Overrides (optional): AXYOM_VERSION, AXYOM_BIN_DIR, AXYOM_KIT_RELEASES (base URL of the
# release downloads).
set -eu

here="$(cd "$(dirname "$0")" && pwd)"
version="${AXYOM_VERSION:-$(cat "$here/VERSION")}"
releases="${AXYOM_KIT_RELEASES:-https://github.com/axyom-hq/axyom-agent-kit/releases/download}"
bin_dir="${AXYOM_BIN_DIR:-$HOME/.local/bin}"

say() { printf 'axyom-install: %s\n' "$*" >&2; }
die() { say "$*"; exit 1; }

case "$(uname -s)" in
  Linux) ;;
  *) die "only Linux is supported for now (this is $(uname -s))" ;;
esac
case "$(uname -m)" in
  x86_64 | amd64) arch=x86_64 ;;
  aarch64 | arm64) arch=aarch64 ;;
  *) die "unsupported architecture: $(uname -m)" ;;
esac

fetch() { # url dest
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then
    wget -q "$1" -O "$2"
  else
    die "needs curl or wget"
  fi
}

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | cut -d' ' -f1
  else
    die "needs sha256sum or shasum"
  fi
}

# 1-2. Binary.
name="axyom-$version-$arch-linux"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT INT TERM
say "downloading axyom $version for $arch"
fetch "$releases/axyom-v$version/$name.tar.gz" "$work/$name.tar.gz" ||
  die "could not download $releases/axyom-v$version/$name.tar.gz"
fetch "$releases/axyom-v$version/$name.tar.gz.sha256" "$work/$name.tar.gz.sha256" ||
  die "could not download the checksum"
expected="$(cut -d' ' -f1 "$work/$name.tar.gz.sha256")"
actual="$(sha256 "$work/$name.tar.gz")"
if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
  die "checksum mismatch: nothing installed"
fi
tar -xzf "$work/$name.tar.gz" -C "$work"
mkdir -p "$bin_dir"
install -m 755 "$work/$name/axyom" "$bin_dir/axyom.new"
mv -f "$bin_dir/axyom.new" "$bin_dir/axyom"
say "installed $bin_dir/axyom"
case ":$PATH:" in
  *":$bin_dir:"*) ;;
  *) say "add it to PATH: export PATH=\"$bin_dir:\$PATH\"" ;;
esac

# 3. Next steps.
"$bin_dir/axyom" --version >/dev/null || die "the installed binary does not run on this machine"
say "next, in this folder ($here):"
say "  axyom login     # asks for your Axyom token (hidden), or takes AXYOM_TOKEN"
say "  axyom claude    # Claude Code with Axyom's skills; other agents: read AGENTS.md"
