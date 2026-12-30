<p align="center"><img src="assets/logo.svg" width="260" alt="A gloriously unshaved yak"></p>

# MajesticOS

An operating system for shaving yaks. It is [Bluefin DX](https://projectbluefin.io)
with a yak on it, built as a container image and booted straight onto hardware.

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

Install stock [Bluefin](https://projectbluefin.io) first, then switch:

```bash
sudo bootc switch ghcr.io/majesticbeast/majesticos:latest
systemctl reboot
```

After the first boot:

```bash
ujust dx-group    # lets you use Docker without sudo, then reboot
ujust yak-tools   # kubectl, helm, k9s, kind, kubectx, goose, mise
```

If you had already picked a wallpaper or accent colour, your choice wins. The new
wallpaper is in Settings, under Appearance.

**Changed your mind?** `sudo bootc rollback` and reboot.

## Try it in a VM first

On any Linux machine with Podman and KVM:

```bash
just build
just build-qcow2
just run-vm-qcow2
```

## Commands

| Command | What it does |
|---|---|
| `ujust yak` | Admire the yak |
| `ujust yak-info` | Show the commit this OS was built from |
| `ujust yak-source` | Copy the OS's own source out of itself |
| `ujust yak-tools` | Install the Kubernetes and AI tools |
| `ujust ask-yak` | Ask Goose about this OS |
| `ujust lab-up` | Start a three-node kind cluster |
| `ujust lab-argocd` | Add Argo CD to it |
| `ujust lab-down` | Delete it |
| `ujust shave` | Tidy up unused images, packages and runtimes |

## Make it yours

| To change | Edit |
|---|---|
| System packages | `PACKAGES` in `build_files/build.sh` |
| Any file on the system | Add it under `system_files/`, at the path it should have |
| Commands | `system_files/usr/share/ublue-os/just/60-custom.just` |
| What the AI agent knows | `AGENTS.md` |
| Artwork | `assets/` has the SVG sources |

Push to `main` and it builds. It also rebuilds daily, which is how you get upstream
security fixes, so do not ignore failed builds. Note that GitHub pauses scheduled
builds on public repos after 60 days without a commit.

**Do not put secrets in this repo.** The whole thing is copied into the public image
at `/usr/share/majesticos/source/`.

## Credits

Built on [Bluefin](https://projectbluefin.io) and
[Universal Blue](https://universal-blue.org), from their
[image template](https://github.com/ublue-os/image-template).
