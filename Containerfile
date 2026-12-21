# Shared base image for all agent projects.
# The Selkies image already includes KDE Plasma, Firefox and Chrome.
# Per-project tools are layered on top by `agentbox`; see tools/.
FROM ghcr.io/selkies-project/selkies-egl-desktop:26.04

USER 0
RUN apt-get update && \
    apt-get install -y --no-install-recommends git curl ca-certificates gnupg && \
    rm -rf /var/lib/apt/lists/*
USER 1000
