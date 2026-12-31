#!/usr/bin/env bash
# Install the two tools CI needs straight from their projects, with fixed checksums.
# This replaces third-party actions, which would run next to the signing key.
# To update one, change its version and its checksum together.
set -euo pipefail

JUST_VERSION=1.60.0
JUST_SHA256=c8f0c3c43a4ad4061857a491dce23427f2828f24cff2ebb6dd8d8024ba79a131
COSIGN_VERSION=3.1.5
COSIGN_SHA256=912502def4baf810eaf36b210a4f51e1da214f9f6d664e2a9a2154cfc67ee0d6

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fetch() { # address, checksum, file name
    curl --fail --location --silent --show-error --retry 3 --output "${TMP}/$3" "$1"
    echo "$2  ${TMP}/$3" | sha256sum -c -
}

fetch "https://github.com/casey/just/releases/download/${JUST_VERSION}/just-${JUST_VERSION}-x86_64-unknown-linux-musl.tar.gz" \
    "$JUST_SHA256" just.tar.gz
tar -xzf "${TMP}/just.tar.gz" -C "$TMP" just
fetch "https://github.com/sigstore/cosign/releases/download/v${COSIGN_VERSION}/cosign-linux-amd64" \
    "$COSIGN_SHA256" cosign

sudo install -m0755 "${TMP}/just" "${TMP}/cosign" /usr/local/bin/
