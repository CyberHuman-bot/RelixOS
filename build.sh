#!/usr/bin/env bash
# Build the RelixOS ISO.
#
#   ./build.sh            build packages + ISO   (output: out/iso/relixos-*.iso)
#   ./build.sh packages   only build the local [relix] package repo
#   ./build.sh clean      remove out/
#
# Run as your normal user; sudo is used only for mkarchiso.
# Needs: archiso base-devel devtools grub  (sudo pacman -S --needed archiso base-devel devtools grub)
set -euo pipefail

ROOT=$(cd "$(dirname "$0")" && pwd)
OUT=$ROOT/out
REPO=$OUT/repo
CACHE=$OUT/cache
PROFILE=$OUT/profile

msg() { printf '\e[1;36m==>\e[0m \e[1m%s\e[0m\n' "$*"; }
die() { printf '\e[31merror:\e[0m %s\n' "$*" >&2; exit 1; }

# Packages with arch=('any') are built on the host. Compiled packages (calamares) are
# built in a clean Arch chroot via devtools, so they don't inherit this machine's
# makepkg.conf (e.g. -march=native) or link against non-Arch libraries.
# Compiled packages are cached in out/cache and reused while pkgver/pkgrel are unchanged;
# arch=any packages are cheap and always rebuilt so config edits are picked up.
build_packages() {
  command -v makepkg >/dev/null || die "makepkg not found (install base-devel)"
  mkdir -p "$CACHE"
  rm -rf "$REPO"; mkdir -p "$REPO"
  local dir name pkgs arch
  for dir in "$ROOT"/pkgs/*/; do
    dir=${dir%/}; name=$(basename "$dir")
    mapfile -t pkgs < <(cd "$dir" && PKGDEST="$CACHE" makepkg --packagelist | grep -v -- '-debug-')
    arch=$(cd "$dir" && bash -c 'source PKGBUILD; echo "${arch[*]}"')
    if [[ $arch != any ]] && all_exist "${pkgs[@]}"; then
      msg "Package $name: up to date (cached)"
    else
      if [[ $arch == any ]]; then
        msg "Building $name (host, arch=any)"
        (cd "$dir" && PKGDEST="$CACHE" makepkg -f --nodeps --noconfirm)
      else
        command -v extra-x86_64-build >/dev/null || die "devtools is needed to build $name (sudo pacman -S devtools)"
        msg "Building $name (clean Arch chroot)"
        (cd "$dir" && extra-x86_64-build -c)
        find "$dir" -maxdepth 1 -name '*.pkg.tar.*' ! -name '*-debug-*' ! -name '*.sig' -exec mv -t "$CACHE" {} +
        find "$dir" -maxdepth 1 -name '*.pkg.tar.*' -delete
        find "$dir" -maxdepth 1 -name '*.log' -delete
      fi
      rm -rf "$dir"/{src,pkg}
      find "$dir" -maxdepth 1 -name '*.tar.gz' -delete   # downloaded sources
      all_exist "${pkgs[@]}" || die "build of $name did not produce: ${pkgs[*]}"
    fi
    cp "${pkgs[@]}" "$REPO/"
  done
  msg "Creating [relix] repo"
  repo-add -q "$REPO/relix.db.tar.gz" "$REPO"/*.pkg.tar.*
  # repo-add creates symlinks; file:// repos are happier with real files
  for f in relix.db relix.files; do cp --remove-destination "$(readlink -f "$REPO/$f")" "$REPO/$f"; done
}

all_exist() { local f; for f in "$@"; do [[ -f $f ]] || return 1; done; }

stage_profile() {
  msg "Staging archiso profile"
  rm -rf "$PROFILE"
  cp -a "$ROOT/archiso" "$PROFILE"
  # Build-time: let mkarchiso pull relix-desktop from our local repo.
  printf '\n[relix]\nSigLevel = Optional TrustAll\nServer = file://%s\n' "$REPO" >>"$PROFILE/pacman.conf"
  # Ship the repo on the ISO so relix-install can put relix-desktop on the target.
  mkdir -p "$PROFILE/airootfs/opt/relix-repo"
  cp -a "$REPO"/. "$PROFILE/airootfs/opt/relix-repo/"
}

build_iso() {
  command -v mkarchiso >/dev/null || die "mkarchiso not found (sudo pacman -S archiso)"
  command -v grub-mkstandalone >/dev/null || die "the ISO's UEFI boot uses GRUB; install its tools on this machine (sudo pacman -S grub; this does not touch your bootloader)"
  msg "Building ISO (sudo mkarchiso)"
  sudo rm -rf "$OUT/work"
  sudo mkarchiso -v -r -w "$OUT/work" -o "$OUT/iso" "$PROFILE"
  sudo chown -R "$(id -u):$(id -g)" "$OUT/iso"
  msg "Done:"; ls -lh "$OUT"/iso/*.iso
}

[[ $EUID -ne 0 ]] || die "run as a normal user (makepkg refuses root); sudo is used where needed"

case "${1:-all}" in
  packages) build_packages ;;
  clean)    sudo rm -rf "$OUT" ;;
  all)      build_packages; stage_profile; build_iso ;;
  *)        die "usage: $0 [all|packages|clean]" ;;
esac
