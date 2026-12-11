#!/bin/sh
# Pruebas de install.sh contra releases de mentira servidas en local, con un `axyom` falso.
# No toca el HOME real: cada caso usa uno temporal.
#
#   tests/install_test.sh
set -eu

kit="$(cd "$(dirname "$0")/.." && pwd)"
root="$(mktemp -d)"
server=""
trap 'kill "$server" 2>/dev/null || true; rm -rf "$root"' EXIT INT TERM
version="$(cat "$kit/VERSION")"
case "$(uname -m)" in x86_64 | amd64) arch=x86_64 ;; *) arch=aarch64 ;; esac
secret="axagent_test_secret_0123456789"
fails=0

make_release() { # dir
  name="axyom-$version-$arch-linux"
  mkdir -p "$1/axyom-v$version" "$root/build/$name"
  printf '#!/bin/sh\necho "axyom %s"\n' "$version" >"$root/build/$name/axyom"
  chmod 755 "$root/build/$name/axyom"
  tar -C "$root/build" -czf "$1/axyom-v$version/$name.tar.gz" "$name"
  (cd "$1/axyom-v$version" && sha256sum "$name.tar.gz" >"$name.tar.gz.sha256")
}

serve() { # dir
  if [ -n "$server" ]; then kill "$server" 2>/dev/null || true; fi
  port="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$1" >/dev/null 2>&1 &
  server=$!
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    curl -fs "http://127.0.0.1:$port/" >/dev/null 2>&1 && break
    sleep 0.2
  done
  releases="http://127.0.0.1:$port"
}

run_install() { # home, extra env...
  h="$1"
  shift
  env -i PATH="/usr/bin:/bin" HOME="$h" AXYOM_KIT_RELEASES="$releases" "$@" \
    sh "$kit/install.sh" </dev/null >"$h/out" 2>&1
}

check() { # description, command...
  d="$1"
  shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fails=$((fails + 1)); fi
}

expect_fail() { # description, command...
  d="$1"
  shift
  if "$@"; then echo "FAIL $d"; fails=$((fails + 1)); else echo "ok   $d"; fi
}

make_release "$root/releases"
serve "$root/releases"

# 1. Bien: instala el binario y no toca ninguna credencial, aunque haya AXYOM_TOKEN.
h="$root/good" && mkdir -p "$h"
check "install exits 0" run_install "$h" AXYOM_TOKEN="$secret"
check "binary installed" test -x "$h/.local/bin/axyom"
check "no credentials written" test ! -e "$h/.config/axyom"
check "token not printed" sh -c "! grep -q '$secret' '$h/out'"
check "points to axyom login" grep -q 'axyom login' "$h/out"
check "points to axyom claude" grep -q 'axyom claude' "$h/out"

# 2. Reinstalar sustituye el binario sin fallar.
check "reinstall exits 0" run_install "$h"

# 3. Checksum alterado: no instala nada.
cp -r "$root/releases" "$root/tampered"
echo "0000000000000000000000000000000000000000000000000000000000000000  x" \
  >"$(ls "$root/tampered/axyom-v$version/"*.sha256)"
serve "$root/tampered"
h="$root/tampered-home" && mkdir -p "$h"
expect_fail "tampered checksum fails" run_install "$h"
check "nothing installed on mismatch" test ! -e "$h/.local/bin/axyom"
check "mismatch is explained" grep -q 'checksum mismatch' "$h/out"

# 4. Versión que no existe: falla y lo dice.
serve "$root/releases"
h="$root/missing" && mkdir -p "$h"
expect_fail "unknown version fails" run_install "$h" AXYOM_VERSION=9.9.9
check "download error explained" grep -q 'could not download' "$h/out"

# 5. El kit lleva lo que espera la CLI: la marca, el plugin y su skill.
check "kit marker present" test -f "$kit/axyom-kit.json"
check "plugin manifest present" test -f "$kit/plugin/.claude-plugin/plugin.json"
check "kb skill present" grep -q '^name: axyom-kb' "$kit/plugin/skills/kb/SKILL.md"
check ".env is ignored by git" grep -qx '.env' "$kit/.gitignore"

echo
if [ "$fails" -ne 0 ]; then
  echo "$fails failed"
  exit 1
fi
echo "all install tests passed"
