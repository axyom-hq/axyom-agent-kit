#!/bin/sh
# Installs the Axyom CLI (`axyom`) for an agent or a person on Linux.
#
#   ./install.sh            # token from AXYOM_TOKEN, or asked without echo
#
# What it does:
#   1. downloads the static `axyom` binary for this machine from the kit's releases,
#   2. checks its sha256 and installs it in ~/.local/bin (or AXYOM_BIN_DIR),
#   3. stores the token in ~/.config/axyom/env with mode 600 (never in this repo),
#   4. runs `axyom whoami` to show who the token belongs to.
#
# The token is never printed. Never paste it in a chat or commit it.
#
# Overrides (optional): AXYOM_VERSION, AXYOM_BIN_DIR, AXYOM_CONFIG (file), AXYOM_URL,
# AXYOM_KIT_RELEASES (base URL of the release downloads).
set -eu

here="$(cd "$(dirname "$0")" && pwd)"
version="${AXYOM_VERSION:-$(cat "$here/VERSION")}"
releases="${AXYOM_KIT_RELEASES:-https://github.com/axyom-hq/axyom-agent-kit/releases/download}"
bin_dir="${AXYOM_BIN_DIR:-$HOME/.local/bin}"
config="${AXYOM_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/axyom/env}"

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

# 3. Token.
token="${AXYOM_TOKEN:-}"
if [ -z "$token" ] && [ -t 0 ]; then
  printf 'Axyom token (input hidden): ' >&2
  stty -echo 2>/dev/null || true
  IFS= read -r token || true
  stty echo 2>/dev/null || true
  printf '\n' >&2
fi
if [ -n "$token" ]; then
  mkdir -p "$(dirname "$config")"
  old_umask="$(umask)"
  umask 077
  {
    echo "# Written by axyom-agent-kit/install.sh. Keep it private (mode 600)."
    if [ -n "${AXYOM_URL:-}" ]; then echo "AXYOM_URL=$AXYOM_URL"; fi
    printf 'AXYOM_TOKEN=%s\n' "$token"
  } >"$config.new"
  umask "$old_umask"
  chmod 600 "$config.new"
  mv -f "$config.new" "$config"
  say "token stored in $config (mode 600)"
elif [ -f "$config" ]; then
  say "no new token given; keeping $config"
else
  die "no token: set AXYOM_TOKEN or run this in a terminal to type it"
fi
unset token

# 4. Check.
if out="$(AXYOM_CONFIG="$config" "$bin_dir/axyom" whoami)"; then
  say "ready. whoami: $out"
  say "agents: read $here/AGENTS.md"
else
  say "the token did not work: $out"
  exit 1
fi
