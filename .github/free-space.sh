#!/usr/bin/env bash
# GitHub's runners come full of software this build never uses. Make room for the image.
set -euo pipefail
df -h /
sudo rm -rf /opt/az /opt/google /opt/hostedtoolcache /opt/microsoft /opt/pipx \
    /usr/lib/firefox /usr/lib/llvm-* /usr/local/.ghcup /usr/local/julia* \
    /usr/local/lib/android /usr/share/dotnet /usr/share/swift
df -h /
