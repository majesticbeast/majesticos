<p align="center"><img src="assets/logo.svg" width="260" alt="A gloriously unshaved yak"></p>

# MajesticOS

An operating system for shaving yaks. It is [Bluefin](https://projectbluefin.io) (Dakota)
with a yak on it, built as a container image and booted straight onto hardware.
It comes with Steam and a gaming kernel, and without the other game launchers.

![MajesticOS desktop in dark mode](assets/screenshots/dark.png)

## Set it up

You need a GitHub account, plus `git`, `gh`, `just` and `cosign`. On Bluefin,
`brew install gh just cosign` covers what is missing.

1. **Put your name on it.**

   ```bash
   just setup <your-github-username>
   ```

2. **Create the repo.** It needs to be called `majesticos`.

   ```bash
   git init -b main && git add . && git commit -m "Release the yak"
   gh repo create majesticos --public --source .
   ```

3. **Create a signing key.** The build fails without it. Never commit `cosign.key`
   (it is already in `.gitignore`), and back it up somewhere safe.

   ```bash
   COSIGN_PASSWORD="" cosign generate-key-pair
   gh secret set SIGNING_SECRET < cosign.key
   git add cosign.pub && git commit -m "Add public key"
   ```

4. **Push, and watch it build.**

   ```bash
   git push -u origin main
   gh run watch
   ```

5. **Make the image public.** On GitHub, open your profile, then Packages,
   `majesticos`, Package settings, and set the visibility to Public if it is not already.

## Install it

Install [Bluefin](https://projectbluefin.io) first. The file is called
`bluefin-stable-x86_64.iso`. **Do not use Bluefin Classic:** it is a different system
underneath, and switching between the two breaks the installation.

Check that you are on the right one. This should print `bluefin-dakota`:

```bash
. /etc/os-release && echo $ID
```

Then install the terminal, so you have one from the first boot, and switch:

```bash
flatpak install flathub app.devsuite.Ptyxis
sudo bootc switch ghcr.io/majesticbeast/majesticos:latest
systemctl reboot
```

After the first boot, turn on signature checks. The first switch could not check
anything, because the key only arrives with MajesticOS. From now on, updates that
were not signed by this repo's CI are refused:

```bash
sudo bootc switch --enforce-container-sigpolicy ghcr.io/majesticbeast/majesticos:latest
```

Then:

```bash
ujust yak-tools      # kubectl, helm, k9s, kind, kubectx, goose, mise
ujust yak-theme on   # applies the full look, then log out and back in
```

In the terminal, pick the MajesticOS palette once in Preferences.

**Changed your mind?** `sudo bootc rollback` and reboot. If it does not start at all,
pick the older entry in the boot menu.

## Try it in a VM first

On any Linux machine with Podman and KVM. This installs the image the same way it goes
onto real hardware, so it is a fair test:

```bash
just build
just build-vm
just run-vm
```

## Commands

| Command | What it does |
|---|---|
| `ujust yak` | Admire the yak |
| `ujust yak-info` | Show the commit this OS was built from |
| `ujust yak-source` | Copy the OS's own source out of itself |
| `ujust yak-tools` | Install the Kubernetes and AI tools |
| `ujust yak-logs` | Browse this boot's system logs in lnav |
| `ujust yak-theme on` or `off` | Switch the desktop theme on or off |
| `ujust ask-yak` | Ask Goose about this OS |
| `ujust lab-up` | Start a three-node kind cluster |
| `ujust lab-argocd` | Add Argo CD to it |
| `ujust lab-down` | Delete it |
| `ujust shave` | Tidy up unused images, packages and runtimes |

## The theme

| Part | Where |
|---|---|
| GNOME Shell | `system_files/usr/share/themes/MajesticOS/` |
| Apps (GTK 4 and libadwaita) | `system_files/usr/share/majesticos/theme/gtk-4.0.css` |
| Terminal palette | `system_files/usr/share/majesticos/theme/majesticos.palette` |
| Folder icons | `system_files/usr/share/icons/MajesticOS/` |
| Yak menu in the top bar | `system_files/usr/share/icons/hicolor/scalable/apps/majesticos-panel.svg` |

It changes colours only, never layout, and leaves the accent colour to Settings.
Apps read their colours from `~/.config/gtk-4.0/gtk.css`, which is copied in at login.
If you already have your own file there, it is left alone. The Shell stays dark in light mode.

Not covered: older GTK 3 apps, Qt apps, browsers, mouse cursors, and the code area in Text Editor.

## Make it yours

| To change | Edit |
|---|---|
| Built-in apps you do not want | `REMOVE_APPS` in `build_files/build.sh` |
| Default Flatpaks you do not want | `REMOVE_FLATPAKS` in `build_files/build.sh` |
| Extra Flatpaks | `system_files/usr/share/flatpak/preinstall.d/` |
| CLI tools that install themselves | `system_files/usr/share/ublue-os/homebrew/preinstall.d/majesticos.Brewfile` |
| CLI tools for `ujust yak-tools` | `system_files/usr/share/ublue-os/homebrew/majesticos.Brewfile` |
| Any file on the system | Add it under `system_files/`, at the path it should have |
| The fish version | `FISH_VERSION` and `FISH_SHA256` in `build_files/build.sh` |
| Commands | `system_files/usr/share/ublue-os/just/60-custom.just` |
| What the AI agent knows | `AGENTS.md` |
| Artwork | `assets/` has the SVG sources. After changing the boot splash, run `build_files/make-splash.py` |

There is no package manager: Dakota is assembled from source, not from Fedora packages.
System software has to be a file in `system_files/`, or be copied from another image in
the `Containerfile`.

Push to `main` and it builds. It also rebuilds daily, which is how you get upstream
security fixes, so do not ignore failed builds. Note that GitHub pauses scheduled
builds on public repos after 60 days without a commit.

**Do not put secrets in this repo.** The whole thing is copied into the public image
at `/usr/share/majesticos/source/`.

## Credits

Built on [Bluefin](https://projectbluefin.io) and
[Universal Blue](https://universal-blue.org), from their
[image template](https://github.com/ublue-os/image-template). The Shell theme is derived
from [GNOME Shell](https://gitlab.gnome.org/GNOME/gnome-shell) and is GPL-2.0-or-later.
So is the bundled [User Themes](https://gitlab.gnome.org/GNOME/gnome-shell-extensions) extension.
Everything else is Apache-2.0.
