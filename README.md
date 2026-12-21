# agentbox

Isolated per-project environments for AI agents on rootless Podman, with
options for desktop environments and GPU acceleration.

Status: early and untested. Today it supports one environment type, a
GPU-accelerated KDE Plasma desktop streamed to your browser, built on
[Selkies](https://github.com/selkies-project/docker-selkies-egl-desktop).
Headless environments and other desktops are planned.

## Requirements

- Podman (rootless)
- For GPU acceleration: NVIDIA Container Toolkit with a CDI spec
  (`nvidia-ctk cdi list` should show `nvidia.com/gpu=all`)

## Quick start

```bash
./agentbox build                                  # build the shared base image
./agentbox tools                                  # list available tools
./agentbox set myproject blender claude-desktop   # choose tools for a project
./agentbox up myproject                           # start it; prints URL and login
./agentbox up myproject ~/code/myproject          # same, sharing a host folder
```

Open the printed URL, accept the self-signed certificate, and log in.

## Managing environments

| Command | What it does |
|---|---|
| `agentbox ls` | List environments and their ports |
| `agentbox url <project>` | Show the URL and password again |
| `agentbox stop <project>` | Stop it, keeping everything |
| `agentbox rm <project>` | Remove the container, keeping the home volume |
| `agentbox purge <project>` | Delete container, image, home volume and settings |

## Remote access

`up` takes `--bind` to choose who can reach a desktop, and `--port` to fix
the host port instead of picking a free one:

```bash
./agentbox up myproject --bind tailscale
./agentbox up myproject --bind lan,tailscale --port 31000
```

| `--bind` | Reachable from |
|---|---|
| `localhost` | This machine only (default) |
| `lan` | The local network, via this machine's LAN address |
| `tailscale` | Your tailnet, via this machine's Tailscale address |
| `all` | Every interface: LAN, Tailscale and anything else |
| an IPv4 address | That address only |

Combine values with commas. Set `AGENTBOX_BIND` to change the default.
Both options apply when a container is created; to change them, run
`agentbox rm <project>` and `up` again. `lan` records the address at that
moment, so recreate the container if your LAN address changes.

## Tools

Each project gets its own image: the base plus the tools you choose.

- Named tools are install scripts in `tools/`, run as root at build time.
  Add your own as `tools/<name>.sh`.
- `apt:<package>` installs any package from the Ubuntu archive.

After changing a project's tools, apply them with
`agentbox rm <project> && agentbox up <project>`. The home volume carries over.

## Isolation notes

- Each project has its own container and home volume; nothing from your
  host home is mounted unless you pass a folder to `up`.
- The desktop is reachable from this machine only by default, with a
  generated password stored in `~/.config/agentbox/`. See "Remote access".
- Network egress is not restricted.
- Sharing the GPU gives the container access to the host's NVIDIA driver.
