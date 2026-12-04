# RelixOS

An Arch Linux–based distribution built around the [MangoWC](https://mangowm.github.io) Wayland compositor.

## Layout

```
build.sh                      build packages + ISO
archiso/                      archiso profile (based on archiso v92 "releng")
  profiledef.sh               ISO name/label/permissions
  packages.x86_64             packages on the live ISO
  pacman.conf                 repos used at build time (vanilla Arch)
  airootfs/                   files overlaid on the live system
    etc/passwd,shadow,group   live user "relix" (no password)
    etc/sysusers.d/           adds relix to wheel/video/audio/input
    etc/systemd/system/       autologin on tty1, NetworkManager, bluetooth
    etc/calamares/            Calamares settings, modules, RelixOS branding
    home/relix/.config/mango/ live-session additions (installer shortcut/notice)
    usr/local/bin/relix-installer  launches Calamares (graphical installer)
    usr/local/bin/relix-install    simple whole-disk CLI installer
  grub/  syslinux/            ISO boot menus (GRUB on UEFI, syslinux on BIOS)
pkgs/relix-desktop/           metapackage: depends on the desktop stack,
  skel/                       installs default dotfiles into /etc/skel
pkgs/calamares/               Calamares 3.4.2 (vendored from the AUR; built in a clean chroot)
pkgs/ckbcomp/                 keymap converter used by Calamares (from the AUR)
```

The `relix-desktop` package is the core of the distribution. It pulls in MangoWC and
everything around it, and installs the default configs. It's built into a local `[relix]`
repo, which is used at ISO build time and shipped on the ISO at `/opt/relix-repo` for the installer.
Calamares and ckbcomp aren't in the official repos, so they're built into the same repo. Calamares is compiled
in a clean Arch chroot (devtools), so it doesn't pick up the build machine's `makepkg.conf` (e.g. `-march=native`)
or non-Arch libraries. The result is cached in `out/cache` until its pkgver/pkgrel changes.

## Build

```sh
sudo pacman -S --needed archiso base-devel devtools grub   # grub: only its tools are used
./build.sh            # → out/iso/relixos-YYYY.MM.DD-x86_64.iso
```

Test it in QEMU (UEFI):

```sh
run_archiso -u -i out/iso/relixos-*.iso
```

## Desktop

| Component        | Choice                        |
|------------------|-------------------------------|
| Compositor       | MangoWC (`mangowm`, Arch extra) |
| Bar              | Waybar with native `mango/*` modules |
| Launcher / menus | Rofi                          |
| Terminal         | Foot                          |
| Notifications    | Mako                          |
| Login            | tty1 autostart via `~/.zprofile` |

Main keys (SUPER = Windows key):

| Key | Action |
|---|---|
| SUPER+Enter | terminal |
| SUPER+D | app launcher |
| SUPER+Q | close window |
| SUPER+1…9 / SUPER+SHIFT+1…9 | view tag / send window to tag |
| SUPER+arrows or H/J/K/L | move focus |
| SUPER+SHIFT+arrows | move window |
| SUPER+F / SUPER+M / SUPER+Space | fullscreen / maximize / float |
| SUPER+N | cycle layout (tile, scroller, grid, …) |
| SUPER+Tab | overview |
| SUPER+V | clipboard history |
| Print / SHIFT+Print | screenshot area / full |
| SUPER+SHIFT+R / SUPER+SHIFT+E | reload config / quit |

## Installing

**Graphical (Calamares):** "Install RelixOS" in the launcher, or SUPER+ALT+I in the live session.
- It copies the live system to disk (`unpackfs` from `airootfs.sfs`), so it works offline.
- It then removes live-only pieces: the live user, autologin, archiso hooks/services, and rescue tools.
- Supports erase-disk, alongside or manual partitioning, ext4/btrfs/xfs, LUKS and swap.
- Installs **GRUB** (UEFI or BIOS) with os-prober for dual-boot.
- The keyboard layout you pick is written into the new user's MangoWC config.
- Config: `archiso/airootfs/etc/calamares/`; install steps: `settings.conf` → `sequence`.

**CLI (`relix-install`):** erases a whole disk, GPT + ext4, GRUB on UEFI (512 MiB ESP at `/boot/efi`)
or BIOS (1 MiB BIOS boot partition), one sudo user. Needs internet.

Both installers leave the system on the official Arch repos only.

## Roadmap

- Host the `[relix]` repo (e.g. GitHub Releases/pages) so installed systems get `relix-desktop` updates
- Package signing key
- Branding: splash, wallpaper, `os-release`
- GRUB theme matching the Relix palette
- Display manager (greetd + tuigreet) instead of tty autostart
