#!/usr/bin/env bash
# Constroi a ISO do Lume Linux (base Ubuntu 26.04 LTS).
# Uso:  sudo ./construir.sh            -> edicao leve (emulador / celular)
#       sudo EDICAO=pc ./construir.sh  -> edicao PC (inclui firmware de placas reais)
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
EDICAO="${EDICAO:-leve}"
SUITE="resolute"
ESPELHO="${ESPELHO:-http://archive.ubuntu.com/ubuntu}"
TRAB="${TRAB:-/var/tmp/lume-$EDICAO}"
RAIZ="$TRAB/raiz"
ISO_DIR="$TRAB/iso"
SAIDA="${SAIDA:-$AQUI/lume-linux-$EDICAO-amd64.iso}"

[ "$(id -u)" = 0 ] || { echo "Rode com sudo." >&2; exit 1; }
case "$EDICAO" in leve|pc) ;; *) echo "EDICAO deve ser leve ou pc" >&2; exit 1;; esac

desmontar() { for d in dev/pts dev sys proc; do mountpoint -q "$RAIZ/$d" && umount -l "$RAIZ/$d" || true; done; }
trap desmontar EXIT
montar() {
  mount -t proc proc "$RAIZ/proc"; mount -t sysfs sys "$RAIZ/sys"
  mount --bind /dev "$RAIZ/dev";   mount --bind /dev/pts "$RAIZ/dev/pts"
  rm -f "$RAIZ/etc/resolv.conf"   # na 2a construcao ele e um link
  cp -L /etc/resolv.conf "$RAIZ/etc/resolv.conf"
}
no_chroot() { chroot "$RAIZ" /usr/bin/env DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 "$@"; }

# 1) Sistema base e pacotes (reaproveitado se ja estiver pronto)
if [ ! -e "$TRAB/base.ok" ]; then
  rm -rf "$RAIZ"; mkdir -p "$RAIZ"
  [ -e "/usr/share/debootstrap/scripts/$SUITE" ] || ln -s gutsy "/usr/share/debootstrap/scripts/$SUITE"
  debootstrap --arch=amd64 --variant=minbase --components=main,universe "$SUITE" "$RAIZ" "$ESPELHO"
  printf '#!/bin/sh\nexit 101\n' > "$RAIZ/usr/sbin/policy-rc.d"; chmod +x "$RAIZ/usr/sbin/policy-rc.d"
  {
    echo "deb $ESPELHO $SUITE main universe"
    echo "deb $ESPELHO $SUITE-updates main universe"
    echo "deb $ESPELHO $SUITE-security main universe"
  } > "$RAIZ/etc/apt/sources.list"
  rm -f "$RAIZ"/etc/apt/sources.list.d/*
  montar
  no_chroot apt-get update
  no_chroot apt-get -y dist-upgrade
  # shellcheck disable=SC2046
  no_chroot apt-get install -y --no-install-recommends $(grep -v '^#' "$AQUI/config/pacotes.txt")
  if [ "$EDICAO" = pc ]; then
    no_chroot apt-get install -y --no-install-recommends linux-image-generic linux-firmware wpasupplicant
  else
    NUCLEO=$(no_chroot apt-cache depends linux-image-generic | awk '$1=="Depends:" && $2 ~ /^linux-(image|modules)-[0-9]/ {print $2}')
    # shellcheck disable=SC2086
    no_chroot apt-get install -y --no-install-recommends $NUCLEO wpasupplicant
  fi
  desmontar
  touch "$TRAB/base.ok"
fi

# 2) Arquivos do Lume por cima
cp -a "$AQUI/rootfs/." "$RAIZ/"
mkdir -p "$RAIZ/usr/share/backgrounds/lume"
find "$AQUI/wallpapers" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) \
  -exec cp {} "$RAIZ/usr/share/backgrounds/lume/" \;
chown -R root:root "$RAIZ/usr/share/lume" "$RAIZ/usr/share/backgrounds/lume"
chmod 755 "$RAIZ/usr/bin/lume-personalizar"
montar
no_chroot sed -i 's/^# *pt_BR.UTF-8 UTF-8/pt_BR.UTF-8 UTF-8/' /etc/locale.gen
no_chroot locale-gen
no_chroot update-locale LANG=pt_BR.UTF-8
ln -sf /usr/share/zoneinfo/America/Bahia "$RAIZ/etc/localtime"
echo America/Bahia > "$RAIZ/etc/timezone"
mkdir -p "$RAIZ/var/crash"
echo lume > "$RAIZ/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 lume\n' > "$RAIZ/etc/hosts"
no_chroot update-initramfs -u
no_chroot apt-get clean
desmontar

# 3) Imagem ISO (boot BIOS e UEFI)
rm -rf "$ISO_DIR"; mkdir -p "$ISO_DIR/casper" "$ISO_DIR/boot/grub" "$ISO_DIR/.disk"
cp "$(ls "$RAIZ"/boot/vmlinuz-* | sort -V | tail -1)" "$ISO_DIR/casper/vmlinuz"
cp "$(ls "$RAIZ"/boot/initrd.img-* | sort -V | tail -1)" "$ISO_DIR/casper/initrd"
echo "Lume Linux $EDICAO amd64" > "$ISO_DIR/.disk/info"
cp "$AQUI/config/grub.cfg" "$ISO_DIR/boot/grub/grub.cfg"
rm -f "$RAIZ/etc/resolv.conf"; ln -s /run/NetworkManager/resolv.conf "$RAIZ/etc/resolv.conf"
: > "$RAIZ/etc/machine-id"
mksquashfs "$RAIZ" "$ISO_DIR/casper/filesystem.squashfs" -noappend -comp zstd -Xcompression-level 19 -b 256K \
  -wildcards -e 'boot/*' 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' 'var/lib/apt/lists/*' 'usr/sbin/policy-rc.d'
grub-mkrescue -o "$SAIDA" "$ISO_DIR" -- -volid LUME
ls -lh "$SAIDA"
