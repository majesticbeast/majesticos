# MajesticOS: notes for AI agents

You are probably reading this on a running MajesticOS machine, at
`/usr/share/majesticos/AGENTS.md`, or in its source repo.

## What this is

A personal, image-based Linux desktop. It is Bluefin Dakota (`ghcr.io/projectbluefin/dakota-gaming:stable`,
based on GNOME OS and the Freedesktop SDK) plus a small custom layer. It is **not** Fedora. The whole OS is an OCI image built by
GitHub Actions, pushed to GHCR, and booted with `bootc`.

- The exact commit running here: `/usr/share/majesticos/build-info`
- The full source of this OS: `/usr/share/majesticos/source/`

## Rules for changing the system

- `/usr` is read-only, and there is no `dnf`, `rpm`, `rpm-ostree` or `apt`. Do not suggest them.
- SELinux is not in use. Podman is included, Docker is not. The boot loader is systemd-boot.
- CLI tools go in Homebrew, GUI apps in Flatpak, project tools in `mise` or devcontainers.
- Only drivers, system services and system config belong in the image. Those are
  changed in the source repo, pushed, built by CI, then applied with
  `sudo bootc upgrade` and a reboot.
- Undo a bad update with `sudo bootc rollback` and a reboot. It does not touch `/var` or `/home`.
- `/etc` is writable, and local edits are merged on update.
- Ask before running anything with `sudo`.

## What MajesticOS adds to Bluefin

| What | Where |
|---|---|
| Boot splash | `/usr/share/plymouth/themes/{bgrt,spinner}/`, also appended to the initramfs. See `build_files/make-splash.py` |
| Wallpaper and orange accent | `/usr/share/glib-2.0/schemas/zz1-majesticos.gschema.override` |
| Terminal yak | `/usr/share/majesticos/fastfetch/yak.txt`, selected in `/etc/ublue-os/fastfetch.json` |
| GNOME Shell theme | `/usr/share/themes/MajesticOS/`, loaded by the user-theme extension |
| App colours | `/usr/share/majesticos/theme/gtk-4.0.css`, copied to `~/.config/gtk-4.0/gtk.css` at login |
| Terminal | Ghostty is removed. Ptyxis comes from Flathub, with our palette in `/usr/share/majesticos/theme/majesticos.palette` |
| Gaming | Steam and the gaming kernel come from Bluefin. Gaming Mode (Gamescope), MangoHud, vkBasalt, InputPlumber and the other launchers are removed in `build_files/build.sh` |
| Removed Bluefin parts | Tailscale, GSConnect, Incus, Report a Problem and some default Flatpaks. The lists are in `build_files/build.sh` |
| Logs and music | lnav (Homebrew, run `ujust yak-logs`) and Amberol (Flathub) replace GNOME Logs and Decibels |
| fish | `/usr/bin/fish`, version pinned in `build_files/build.sh`. Bash is still the login shell and hands terminals to fish in `/usr/share/majesticos/start-fish.sh` |
| CI security | `.github/workflows/build.yml` has its rules at the top. `just verify-base` checks Bluefin's signature before each build |
| Signed updates only | `/usr/lib/pki/containers/majesticos.pub` (from `cosign.pub`), a rule in `/etc/containers/policy.json` and `/etc/containers/registries.d/majesticos.yaml`, all written by `build_files/build.sh` |
| Folder icons | `/usr/share/icons/MajesticOS/` |
| Theme switch | `ujust yak-theme on` or `off`, which runs `/usr/libexec/majesticos-theme` |
| Yak menu in the top bar | Bluefin's Custom Command Menu extension, with our icon set in `/etc/dconf/db/distro.d/99-majesticos` |
| `ujust` recipes | `/usr/share/ublue-os/just/60-custom.just` |
| Terminal greeting | `/etc/uwelcome/config.toml` |
| Higher inotify limits for kind | `/usr/lib/sysctl.d/90-majesticos-kind.conf` |
| `br_netfilter` at boot, for kind | `/usr/lib/modules-load.d/majesticos-kind.conf` |
| Kubernetes lab config | `/usr/share/majesticos/lab/kind.yaml` |
| CLI tool list | `/usr/share/ublue-os/homebrew/majesticos.Brewfile` |

Everything else comes from Bluefin: https://docs.projectbluefin.io

## Known quirks

- If a GNOME app or the Shell looks wrong, try `ujust yak-theme off` and log out and
  back in. That shows whether the theme is to blame.
- Never switch between this and anything based on Bluefin Classic or Fedora. It needs a reinstall.
- `ID` in `/usr/lib/os-release` is `bluefin-dakota` on purpose.
- The authoritative image name is in `sudo bootc status`.
