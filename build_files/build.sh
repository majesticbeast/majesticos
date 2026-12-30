#!/usr/bin/env bash
# Runs once, inside the image, at build time.
set -euxo pipefail

SHARE=/usr/share/majesticos

### 1. Files ##################################################################
cp -avf /ctx/system_files/. /

### 2. Packages ###############################################################
# Keep this list short: things that need root, boot, or the kernel.
# CLI tools belong in system_files/usr/share/ublue-os/homebrew/majesticos.Brewfile
PACKAGES=(
    # example-package
)
if ((${#PACKAGES[@]})); then
    dnf5 install -y "${PACKAGES[@]}"
    dnf5 clean all
fi

### 3. Identity ###############################################################
# ID stays "bluefin" on purpose: tools use it to decide how to behave.
# image-info.json is also left alone, so `ujust rebase-helper` still knows the
# way back to stock Bluefin.
OS_RELEASE=/usr/lib/os-release
VERSION_DATE="$(date -u +%Y%m%d)"

set_os_release() {
    local key="$1" value="$2"
    sed -i "/^${key}=/d" "$OS_RELEASE"
    echo "${key}=\"${value}\"" >>"$OS_RELEASE"
}
set_os_release PRETTY_NAME "MajesticOS ${VERSION_DATE} (${GIT_SHA})"
set_os_release DEFAULT_HOSTNAME "majesticos"
set_os_release LOGO "majesticos"
set_os_release HOME_URL "https://github.com/${IMAGE_OWNER}/majesticos"
set_os_release BUG_REPORT_URL "https://github.com/${IMAGE_OWNER}/majesticos/issues"

### 4. The OS that knows itself ###############################################
mkdir -p "$SHARE/source"
cp -a /ctx/. "$SHARE/source/"
install -m0644 /ctx/AGENTS.md "$SHARE/AGENTS.md"
cat >"$SHARE/build-info" <<EOF
image=ghcr.io/${IMAGE_OWNER,,}/majesticos
commit=${GIT_SHA}
built=$(date -u +%Y-%m-%dT%H:%M:%SZ)
EOF
sed -i "s|@BUILD@|${VERSION_DATE} (${GIT_SHA})|" /usr/share/ublue-os/motd/template.md

### 5. Desktop defaults #######################################################
glib-compile-schemas /usr/share/glib-2.0/schemas
gtk-update-icon-cache -f /usr/share/icons/hicolor || true

### 6. Boot splash ############################################################
# Reuse Plymouth's stock spinner frames and password prompt, with our artwork.
THEME=/usr/share/plymouth/themes/majesticos
for image in /usr/share/plymouth/themes/spinner/*.png; do
    [[ -e "${THEME}/${image##*/}" ]] || cp -a "$image" "$THEME/"
done

# The splash lives in the initramfs, so that has to be rebuilt.
KERNELS=(/usr/lib/modules/*/vmlinuz)
if ((${#KERNELS[@]} != 1)); then
    echo "Expected exactly one kernel, found: ${KERNELS[*]}" >&2
    exit 1
fi
KVER="$(basename "$(dirname "${KERNELS[0]}")")"
export DRACUT_NO_XATTR=1
dracut --no-hostonly --kver "$KVER" --reproducible --add ostree \
    -f "/usr/lib/modules/${KVER}/initramfs.img"
chmod 0600 "/usr/lib/modules/${KVER}/initramfs.img"
