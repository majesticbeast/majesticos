#!/usr/bin/env bash
# Runs once, inside the image, at build time.
#
# Dakota has no package manager. Anything added to the image has to be a file
# in system_files/, or copied from another image in the Containerfile. CLI tools
# belong in system_files/usr/share/ublue-os/homebrew/majesticos.Brewfile
set -euxo pipefail

SHARE=/usr/share/majesticos
VERSION_DATE="$(date -u +%Y%m%d)"

### 0. Is this the right base? ################################################
# MajesticOS moved from Bluefin Classic (Fedora) to Dakota. The two cannot be
# mixed on one disk, so refuse to build on the wrong one.
grep -q '^ID="\?bluefin-dakota"\?$' /usr/lib/os-release || {
    echo "The base image is not Bluefin Dakota. Check FROM in the Containerfile." >&2
    exit 1
}
[[ -x /usr/bin/steam ]] || {
    echo "The base image has no Steam. FROM should be the dakota-gaming image." >&2
    exit 1
}

### 1. Files ##################################################################
cp -avf /ctx/system_files/. /

### 2. Things we do not want ##################################################
# Built-in apps: add a word here, and every file and folder with it in its name
# goes. Only list apps, never libraries or parts of GNOME. This hides them from
# the system but does not make the download smaller, because they are still in
# the Bluefin layers underneath.
REMOVE_APPS=(
    ghostty # replaced by Ptyxis, see system_files/usr/share/flatpak/preinstall.d

    # Gaming extras that Steam does not need
    gamescope        # Gaming Mode, the full-screen Steam session
    mangohud         # FPS overlay
    mangoplot        # part of MangoHud
    vkbasalt         # sharpening and color filters
    inputplumber     # built-in controls on handhelds
    gamecontrollerdb # extra controller layouts. Steam has its own

    # Two libraries, which are only in the image for the apps above
    luajit # Gamescope
    libiio # InputPlumber

    # Bluefin extras
    tailscale            # VPN, its service and its top bar menu
    gsconnect            # phone link
    incus                # container and VM manager
    lxcfs                # part of Incus
    cowsql               # part of Incus
    bluefin-report       # "Report a Problem", which Homebrew installs at login
    projectbluefin.Report # its launcher and icons
)
for app in "${REMOVE_APPS[@]}"; do
    # A short or empty word would match half the system
    if ((${#app} < 4)); then
        echo "'${app}' is too short to remove safely." >&2
        exit 1
    fi
    # Terminal definitions stay, so SSH from someone else's Ghostty still works
    mapfile -t FOUND < <(find /usr /etc -xdev -iname "*${app}*" -not -path "*/terminfo/*" \
        -not -path "${SHARE}/*" -prune)
    if ((${#FOUND[@]} == 0)); then
        echo "Nothing called ${app} is left in Bluefin. Take it off the list." >&2
        exit 1
    fi
    rm -rf "${FOUND[@]}"
done

# Parts of Gaming Mode that do not have "gamescope" in their name. No error if one is
# missing, because upstream may rename or drop them.
rm -rf \
    /usr/bin/{export-gpu,jupiter-biosupdate,steam-http-loader,steamos-polkit-helpers} \
    /usr/bin/{steamos-select-branch,steamos-session-select,steamos-update} \
    /usr/libexec/{dakota-session-switch,ogc,os-session-select} \
    /usr/share/applications/io.projectbluefin.dakota.ReturnToGamingMode.desktop \
    /usr/share/applications/steam_http_loader.desktop \
    /usr/share/polkit-1/actions/io.projectbluefin.dakota.session-switch.policy \
    /usr/share/polkit-1/actions/org.chimeraos.update.policy

# The last pieces of Incus, and the `ujust report` command. "lxc" and "raft" are too
# short for the list above: they also match kernel modules and unrelated files.
rm -rf /usr/lib/*/liblxc.so* /usr/lib/*/libraft.so* /usr/{bin,sbin}/init.lxc* \
    /usr/{lib,libexec,share}/lxc /usr/share/ublue-os/just/60-report.just

# Default Flatpaks: these are installed on first boot. Use the names of the files
# in /usr/share/flatpak/preinstall.d, without .preinstall
REMOVE_FLATPAKS=(
    com.github.Matoking.protontricks
    com.heroicgameslauncher.hgl
    com.usebottles.bottles
    com.vysp3r.ProtonPlus
    io.github.benjamimgois.goverlay
    net.lutris.Lutris

    com.github.PintaProject.Pinta
    org.gnome.Calendar
    org.gnome.Connections
    org.gnome.Contacts
    org.gnome.Decibels # replaced by Amberol, in system_files/usr/share/flatpak/preinstall.d
    org.gnome.Logs     # replaced by lnav, in system_files/usr/share/ublue-os/homebrew/preinstall.d
    org.gnome.Maps
    org.gnome.Snapshot
    org.gnome.Weather
    org.gnome.clocks
)
# `ujust install-system-flatpaks` has a list of its own
FLATPAK_BREWFILE=/usr/share/ublue-os/homebrew/system-flatpaks.Brewfile
for app in "${REMOVE_FLATPAKS[@]}"; do
    rm "/usr/share/flatpak/preinstall.d/${app}.preinstall"
    if [[ -e "$FLATPAK_BREWFILE" ]]; then
        sed -i "/^flatpak \"${app}\"/d" "$FLATPAK_BREWFILE"
    fi
done

# "Open in Terminal" in Files goes through a small helper that starts Ghostty.
# Point it at Ptyxis instead.
HELPER=/usr/libexec/dakota-console-shim
sed -i 's|^        \[GHOSTTY, .*\],$|        ["/usr/bin/flatpak", "run", "app.devsuite.Ptyxis", "--new-window", "-d", directory],|' "$HELPER"
grep -q "app.devsuite.Ptyxis" "$HELPER"

# Music files open in Amberol
MIME=/etc/xdg/mimeapps.list
grep -q '^\[Default Applications\]$' "$MIME"
for type in aac flac mp4 mpeg ogg opus wav x-flac x-vorbis+ogg x-opus+ogg x-wav; do
    sed -i "/^audio\/${type}=/d" "$MIME"
    sed -i "/^\[Default Applications\]$/a audio/${type}=io.bassi.Amberol.desktop" "$MIME"
done

# Whatever was removed above, Steam and its 32-bit libraries have to survive
for file in /usr/bin/steam /usr/lib/steam/bin_steam.sh /usr/lib/i386-linux-gnu/libc.so.6 \
    /usr/lib/udev/rules.d/60-steam-input.rules /usr/lib/sysctl.d/60-gaming.conf; do
    [[ -e "$file" ]] || {
        echo "Steam needs ${file}, but it is gone." >&2
        exit 1
    }
done

### 3. Identity ###############################################################
# ID stays "bluefin-dakota" on purpose: tools use it to decide how to behave.
OS_RELEASE=/usr/lib/os-release

set_os_release() {
    local key="$1" value="$2"
    grep -q "^${key}=" "$OS_RELEASE"
    sed -i "s|^${key}=.*|${key}=\"${value}\"|" "$OS_RELEASE"
}
set_os_release NAME "MajesticOS"
set_os_release PRETTY_NAME "MajesticOS ${VERSION_DATE} (${GIT_SHA})"
set_os_release DEFAULT_HOSTNAME "majesticos"
set_os_release LOGO "majesticos"
set_os_release HOME_URL "https://github.com/${IMAGE_OWNER}/majesticos"
set_os_release BUG_REPORT_URL "https://github.com/${IMAGE_OWNER}/majesticos/issues"

# Login screen
install -m0644 /ctx/assets/lockup-dark.svg /usr/share/pixmaps/bluefin-gdm-wordmark.svg

# Only accept updates signed with our key. CI signs with SIGNING_SECRET, and
# cosign.pub is its other half. Without this rule the policy's catch-all
# accepts any image from our repo, signed or not.
OUR_IMAGE="ghcr.io/${IMAGE_OWNER,,}/majesticos"
OUR_KEY=/usr/lib/pki/containers/majesticos.pub
POLICY=/etc/containers/policy.json
install -Dm0644 /ctx/cosign.pub "$OUR_KEY"
cat >/etc/containers/registries.d/majesticos.yaml <<EOF
docker:
  ${OUR_IMAGE}:
    use-sigstore-attachments: true
EOF
jq --arg image "$OUR_IMAGE" --arg key "$OUR_KEY" \
    '.transports.docker[$image] = [{type: "sigstoreSigned", keyPath: $key, signedIdentity: {type: "matchRepository"}}]' \
    "$POLICY" >/tmp/policy.json
install -m0644 /tmp/policy.json "$POLICY"
jq -e --arg image "$OUR_IMAGE" '.transports.docker[$image][0].type == "sigstoreSigned"' "$POLICY" >/dev/null

### 4. Fish ###################################################################
# The fish project's own standalone build. To update it, change both lines. The
# checksum comes from: curl -L <the address below> | sha256sum
FISH_VERSION=4.9.3
FISH_SHA256=8f643d10ad1abb0ef7072764c01ceb5cf61b2d373fda400cf60f0bad69b7e095
curl --fail --location --silent --show-error --retry 3 --output /tmp/fish.tar.xz \
    "https://github.com/fish-shell/fish-shell/releases/download/${FISH_VERSION}/fish-${FISH_VERSION}-linux-x86_64.tar.xz"
echo "${FISH_SHA256}  /tmp/fish.tar.xz" | sha256sum -c -
tar -xJf /tmp/fish.tar.xz -C /tmp fish
install -m0755 /tmp/fish /usr/bin/fish
/usr/bin/fish --version
grep -qx /usr/bin/fish /etc/shells 2>/dev/null || echo /usr/bin/fish >>/etc/shells

# Open terminals in fish, see system_files/usr/share/majesticos/start-fish.sh
cat >>/etc/bashrc <<'EOF'

# MajesticOS: open terminals in fish
. /usr/share/majesticos/start-fish.sh
EOF
# Check that bash really reads it, as a login shell and as a normal one
for flags in -xic -xlic; do
    TRACE="$(HOME=/etc/skel bash "$flags" true 2>&1 </dev/null || true)"
    [[ "$TRACE" == *start-fish.sh* ]] || {
        echo "bash ${flags} does not read start-fish.sh, so terminals would not open in fish." >&2
        exit 1
    }
done

### 5. The OS that knows itself ###############################################
mkdir -p "$SHARE/source"
cp -a /ctx/. "$SHARE/source/"
install -m0644 /ctx/AGENTS.md "$SHARE/AGENTS.md"
cat >"$SHARE/build-info" <<EOF
image=ghcr.io/${IMAGE_OWNER,,}/majesticos
commit=${GIT_SHA}
built=$(date -u +%Y-%m-%dT%H:%M:%SZ)
EOF

### 6. Desktop defaults #######################################################
# Extensions are a single list, so change Bluefin's instead of replacing it. More than
# one file sets that list and the last one wins, so change all of them.
USER_THEME="user-theme@gnome-shell-extensions.gcampax.github.com"
mapfile -t SCHEMAS < <(grep -l "^enabled-extensions" /usr/share/glib-2.0/schemas/*.gschema.override)
if ((${#SCHEMAS[@]} == 0)); then
    echo "Bluefin's list of enabled extensions has moved." >&2
    exit 1
fi
for schema in "${SCHEMAS[@]}"; do
    sed -i -e "/^enabled-extensions/ s/, 'gsconnect@andyholmes.github.io'//" \
        -e "/^enabled-extensions/ s/]/, '${USER_THEME}']/" "$schema"
    grep -q "^enabled-extensions.*${USER_THEME}" "$schema"
done

glib-compile-schemas /usr/share/glib-2.0/schemas
dconf update /etc/dconf/db

# A stale icon cache hides new icons. Having none is fine, only slower.
for theme in hicolor MajesticOS; do
    gtk-update-icon-cache -f "/usr/share/icons/${theme}" ||
        rm -f "/usr/share/icons/${theme}/icon-theme.cache"
done

### 7. Boot splash ############################################################
# See build_files/make-splash.py for how this works. Nothing that was in the
# boot image is changed or removed.
IMAGES=(/usr/lib/modules/*/initramfs.img)
if ((${#IMAGES[@]} != 1)) || [[ ! -s "${IMAGES[0]}" ]]; then
    echo "Expected exactly one initramfs, found: ${IMAGES[*]}" >&2
    exit 1
fi
SIZE="$(stat -c %s "${IMAGES[0]}")"
{
    # Archives have to start on a 4 byte boundary
    head -c "$(((4 - SIZE % 4) % 4))" /dev/zero
    cat /ctx/build_files/splash.cpio
} >>"${IMAGES[0]}"
