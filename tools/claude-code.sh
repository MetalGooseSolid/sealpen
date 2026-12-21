#!/usr/bin/env bash
# Claude Code CLI from Anthropic's apt repository (stable channel).
# Steps follow https://code.claude.com/docs/en/setup
set -euo pipefail
key=/etc/apt/keyrings/claude-code.asc
want=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE

install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://downloads.claude.ai/keys/claude-code.asc -o "$key"
got="$(gpg --show-keys --with-colons "$key" | awk -F: '$1=="fpr"{print $10; exit}')"
[[ "$got" == "$want" ]] || { echo "unexpected signing key fingerprint: $got" >&2; exit 1; }

echo "deb [signed-by=$key] https://downloads.claude.ai/claude-code/apt/stable stable main" \
  > /etc/apt/sources.list.d/claude-code.list

apt-get update
apt-get install -y --no-install-recommends claude-code
rm -rf /var/lib/apt/lists/*
