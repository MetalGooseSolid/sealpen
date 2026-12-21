#!/usr/bin/env bash
# Blender, official build from blender.org (includes Cycles CUDA and OptiX).
#
# Ubuntu's own blender package is built without NVIDIA GPU rendering, so
# Cycles reports "No compatible GPUs found". The official build includes it.
# Set BLENDER_VERSION=X.Y.Z here to pin a release instead of the latest.
set -euo pipefail

version="${BLENDER_VERSION:-latest}"
base="https://download.blender.org/release"

apt-get update

# blender.org publishes Linux builds for x86-64 only.
if [[ "$(dpkg --print-architecture)" != "amd64" ]]; then
  echo "blender: no official build for this architecture; using the Ubuntu package" >&2
  apt-get install -y --no-install-recommends blender
  rm -rf /var/lib/apt/lists/*
  exit 0
fi

# Libraries the official build expects from the system (already present on
# desktop profiles; needed for headless rendering too).
apt-get install -y --no-install-recommends \
  ca-certificates curl xz-utils \
  libx11-6 libxrender1 libxxf86vm1 libxfixes3 libxi6 libxkbcommon0 libsm6 \
  libgl1 libegl1
rm -rf /var/lib/apt/lists/*

# Newest X.Y.Z with a Linux build in release series "BlenderX.Y", or nothing.
newest_in() {
  curl -fsSL "$base/$1/" \
    | grep -oE 'blender-[0-9]+\.[0-9]+\.[0-9]+-linux-x64\.tar\.xz' \
    | sed -E 's/^blender-([0-9.]+)-linux.*/\1/' | sort -uV | tail -n1
}

if [[ "$version" == "latest" ]]; then
  version=""
  # Walk the release series from newest to oldest until one has a Linux build.
  for series in $(curl -fsSL "$base/" | grep -oE 'Blender[0-9]+\.[0-9]+/' | tr -d / | sort -urV); do
    version="$(newest_in "$series" || true)"
    [[ -n "$version" ]] && break
  done
  [[ -n "$version" ]] || { echo "blender: could not find a release at $base" >&2; exit 1; }
else
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "blender: BLENDER_VERSION must look like 4.5.1" >&2; exit 1; }
  series="Blender${version%.*}"
fi

file="blender-$version-linux-x64.tar.xz"
echo "blender: installing $version from $base/$series/"

cd /tmp
curl -fL --retry 3 -o "$file" "$base/$series/$file"

# Verify against the checksum list published with the release.
curl -fsSL -o blender.sha256 "$base/$series/blender-$version.sha256"
grep -F " $file" blender.sha256 > blender.sha256.one \
  || { echo "blender: $file is not in the published checksum list" >&2; exit 1; }
sha256sum -c blender.sha256.one

rm -rf /opt/blender
mkdir -p /opt/blender
tar -xJf "$file" -C /opt/blender --strip-components=1
rm -f "$file" blender.sha256 blender.sha256.one

ln -sf /opt/blender/blender /usr/local/bin/blender

# Application-menu entry for desktop profiles.
if [[ -f /opt/blender/blender.desktop ]]; then
  install -D -m 0644 /opt/blender/blender.desktop /usr/share/applications/blender.desktop
fi
if [[ -f /opt/blender/blender.svg ]]; then
  install -D -m 0644 /opt/blender/blender.svg /usr/share/icons/hicolor/scalable/apps/blender.svg
fi

blender --version | head -n1
