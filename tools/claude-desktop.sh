#!/usr/bin/env bash
# Claude Desktop (Linux beta) from Anthropic's apt repository.
# profiles: kde
# Steps follow https://code.claude.com/docs/en/desktop-linux
set -euo pipefail
key=/usr/share/keyrings/claude-desktop-archive-keyring.asc
want=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE

curl -fsSLo "$key" https://downloads.claude.ai/claude-desktop/key.asc
got="$(gpg --show-keys --with-colons "$key" | awk -F: '$1=="fpr"{print $10; exit}')"
[[ "$got" == "$want" ]] || { echo "unexpected signing key fingerprint: $got" >&2; exit 1; }

echo "deb [arch=amd64,arm64 signed-by=$key] https://downloads.claude.ai/claude-desktop/apt/stable stable main" \
  > /etc/apt/sources.list.d/claude-desktop.list

apt-get update
# --no-install-recommends skips QEMU, which only Cowork uses and which needs
# KVM access that this container does not have.
apt-get install -y --no-install-recommends claude-desktop
rm -rf /var/lib/apt/lists/*
