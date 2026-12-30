# MajesticOS: notes for AI agents

You are probably reading this on a running MajesticOS machine, at
`/usr/share/majesticos/AGENTS.md`, or in its source repo.

## What this is

A personal, image-based Linux desktop. It is Bluefin DX (`ghcr.io/ublue-os/bluefin-dx:stable`,
GNOME on Fedora) plus a small custom layer. The whole OS is an OCI image built by
GitHub Actions, pushed to GHCR, and booted with `bootc`.

- The exact commit running here: `/usr/share/majesticos/build-info`
- The full source of this OS: `/usr/share/majesticos/source/`

## Rules for changing the system

- `/usr` is read-only. Do not suggest `dnf install` on the running system.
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
| Boot splash | `/usr/share/plymouth/themes/majesticos/`, selected in `/etc/plymouth/plymouthd.conf` |
| Wallpaper and orange accent | `/usr/share/glib-2.0/schemas/zz1-majesticos.gschema.override` |
| Terminal yak | `/usr/share/majesticos/fastfetch/yak.txt`, selected in `/etc/ublue-os/fastfetch.json` |
| Top bar icon | `/etc/dconf/db/distro.d/99-majesticos` |
| `ujust` recipes | `/usr/share/ublue-os/just/60-custom.just` |
| Terminal greeting | `/usr/share/ublue-os/motd/template.md` |
| Higher inotify limits for kind | `/usr/lib/sysctl.d/90-majesticos-kind.conf` |
| Kubernetes lab config | `/usr/share/majesticos/lab/kind.yaml` |
| CLI tool list | `/usr/share/ublue-os/homebrew/majesticos.Brewfile` |

Everything else comes from Bluefin: https://docs.projectbluefin.io

## Known quirks

- `/usr/share/ublue-os/image-info.json` still says `bluefin-dx`. That is deliberate:
  `ujust rebase-helper` uses it to get back to stock Bluefin. It also means
  `ujust rebase-helper` and `ujust toggle-devmode` switch *away* from MajesticOS.
- `ID` in `/usr/lib/os-release` is `bluefin`, also deliberate.
- The authoritative image name is in `sudo bootc status`.
