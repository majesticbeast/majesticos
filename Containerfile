# MajesticOS: an operating system for shaving yaks.

# Everything in this repo is available to the build, and gets baked into the
# image too, so the OS carries its own source. See .containerignore for what is
# deliberately left out (your signing key, most importantly).
FROM scratch AS ctx
COPY . /

# Bluefin (Dakota), gaming edition: GNOME OS based, not Fedora. It adds Steam and a
# gaming kernel. The rest of its gaming extras are removed in build_files/build.sh
FROM ghcr.io/projectbluefin/dakota-gaming:stable

ARG GIT_SHA=dev
ARG IMAGE_OWNER=unknown

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    GIT_SHA="${GIT_SHA}" IMAGE_OWNER="${IMAGE_OWNER}" bash /ctx/build_files/build.sh

RUN bootc container lint
