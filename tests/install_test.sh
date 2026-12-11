#!/bin/sh
# Pruebas de install.sh contra releases de mentira servidas en local, con un `axyom` falso
# (un script que imita `whoami`). No toca el HOME real: cada caso usa uno temporal.
#
#   tests/install_test.sh
set -eu

kit="$(cd "$(dirname "$0")/.." && pwd)"
root="$(mktemp -d)"
trap 'kill "$server" 2>/dev/null || true; rm -rf "$root"' EXIT INT TERM
version="$(cat "$kit/VERSION")"
case "$(uname -m)" in x86_64 | amd64) arch=x86_64 ;; *) arch=aarch64 ;; esac
secret="axagent_test_secret_0123456789"
fails=0

# Una release falsa: el binario lee el token del fichero de AXYOM_CONFIG o del entorno.
make_release() { # dir
  name="axyom-$version-$arch-linux"
  mkdir -p "$1/axyom-v$version" "$root/build/$name"
  cat >"$root/build/$name/axyom" <<'EOF'
#!/bin/sh
token="${AXYOM_TOKEN:-}"
[ -z "$token" ] && [ -f "${AXYOM_CONFIG:-}" ] && token="$(sed -n 's/^AXYOM_TOKEN=//p' "$AXYOM_CONFIG")"
if [ "$token" = "bad" ] || [ -z "$token" ]; then
  echo '{"ok":false,"error":"unauthorized","message":"the token is missing, wrong or revoked"}'
  exit 1
fi
echo '{"ok":true,"credential":{"name":"acme-agent","client":{"domain":"acme.example"}}}'
EOF
  chmod 755 "$root/build/$name/axyom"
  tar -C "$root/build" -czf "$1/axyom-v$version/$name.tar.gz" "$name"
  (cd "$1/axyom-v$version" && sha256sum "$name.tar.gz" >"$name.tar.gz.sha256")
}

serve() { # dir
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

make_release "$root/releases"
serve "$root/releases"

# 1. Bien: instala, guarda el token con 600 y no lo imprime.
h="$root/good" && mkdir -p "$h"
check "install with AXYOM_TOKEN exits 0" run_install "$h" AXYOM_TOKEN="$secret"
check "binary installed" test -x "$h/.local/bin/axyom"
check "config is mode 600" test "$(stat -c %a "$h/.config/axyom/env")" = 600
check "config holds the token" grep -q "^AXYOM_TOKEN=$secret\$" "$h/.config/axyom/env"
check "token not printed" sh -c "! grep -q '$secret' '$h/out'"
check "whoami shown" grep -q 'acme.example' "$h/out"

# 2. Checksum alterado: no instala nada.
cp -r "$root/releases" "$root/tampered"
echo "0000000000000000000000000000000000000000000000000000000000000000  x" \
  >"$(ls "$root/tampered/axyom-v$version/"*.sha256)"
kill "$server"
serve "$root/tampered"
h="$root/tampered-home" && mkdir -p "$h"
if run_install "$h" AXYOM_TOKEN="$secret"; then
  echo "FAIL tampered checksum must fail"
  fails=$((fails + 1))
else
  echo "ok   tampered checksum fails"
fi
check "nothing installed on mismatch" test ! -e "$h/.local/bin/axyom"
check "mismatch is explained" grep -q 'checksum mismatch' "$h/out"
kill "$server"
serve "$root/releases"

# 3. Token malo: instala el binario pero sale ≠0 y lo dice.
h="$root/bad" && mkdir -p "$h"
if run_install "$h" AXYOM_TOKEN=bad; then
  echo "FAIL bad token must fail"
  fails=$((fails + 1))
else
  echo "ok   bad token fails"
fi
check "bad token explained" grep -q 'did not work' "$h/out"

# 4. Sin token y sin terminal: no inventa nada.
h="$root/none" && mkdir -p "$h"
if run_install "$h"; then
  echo "FAIL no token must fail"
  fails=$((fails + 1))
else
  echo "ok   no token fails"
fi
check "no config written" test ! -e "$h/.config/axyom/env"

echo
if [ "$fails" -ne 0 ]; then
  echo "$fails failed"
  exit 1
fi
echo "all install tests passed"
