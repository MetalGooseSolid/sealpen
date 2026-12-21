#!/usr/bin/env bash
# Blender from the Ubuntu archive.
set -euo pipefail
apt-get update
apt-get install -y --no-install-recommends blender
rm -rf /var/lib/apt/lists/*
