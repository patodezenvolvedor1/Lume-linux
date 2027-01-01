#!/usr/bin/env bash
# Confere perfis e tira uma foto de cada um num desktop virtual.
# Uso: ./testar.sh                      (testa meu-perfil.perfil)
#      ./testar.sh a.perfil b.perfil    (testa varios)
# As fotos saem em laboratorio/resultado/
set -euo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"
export APP="$AQUI/../rootfs/usr/bin/lume-personalizar"
export LUME_DADOS="$AQUI/../rootfs/usr/share/lume"
export SAIDA="${SAIDA:-$AQUI/resultado}"

[ $# -gt 0 ] || set -- "$AQUI/meu-perfil.perfil"
ARQUIVOS=()
for f in "$@"; do
  echo "== $(basename "$f")"
  python3 "$APP" validar "$f"
  ARQUIVOS+=("$(realpath "$f")")
done

for c in Xvfb xfce4-panel xfwm4 xfdesktop xfsettingsd dbus-run-session import; do
  command -v "$c" >/dev/null || { echo "Sem '$c' aqui: so conferi o texto (foto precisa de XFCE, xvfb e imagemagick)."; exit 0; }
done

mkdir -p "$SAIDA"
CASA="$(mktemp -d)"
export HOME="$CASA" XDG_CONFIG_HOME="$CASA/.config" XDG_CACHE_HOME="$CASA/.cache" XDG_RUNTIME_DIR="$CASA/run"
export LANG="${LANG:-pt_BR.UTF-8}" DISPLAY=:97 XDG_CURRENT_DESKTOP=XFCE NO_AT_BRIDGE=1
mkdir -m 700 "$XDG_RUNTIME_DIR"
mkdir -p "$XDG_CONFIG_HOME/lume/wallpapers"
cp "$AQUI"/../wallpapers/*.jpg "$AQUI"/../wallpapers/*.png "$XDG_CONFIG_HOME/lume/wallpapers/" 2>/dev/null || true
Xvfb "$DISPLAY" -screen 0 1280x720x24 >"$CASA/xvfb.log" 2>&1 &
TELA=$!
trap 'kill $TELA 2>/dev/null || true; rm -rf "$CASA"' EXIT
sleep 2

dbus-run-session -- bash -c '
  xfsettingsd >/dev/null 2>&1 &
  xfwm4 >/dev/null 2>&1 &
  xfce4-panel >/dev/null 2>&1 &
  xfdesktop >/dev/null 2>&1 &
  sleep 5
  for f in "$@"; do
    nome=$(basename "$f" .perfil)
    python3 "$APP" aplicar "$f"
    sleep 4
    python3 "$APP" >/dev/null 2>&1 &
    janela=$!
    sleep 6
    import -window root "$SAIDA/$nome.png"
    echo "foto: $SAIDA/$nome.png"
    kill $janela 2>/dev/null || true
    sleep 1
  done
  kill $(jobs -p) 2>/dev/null || true
  xfce4-panel --quit >/dev/null 2>&1 || true
' testar "${ARQUIVOS[@]}"
