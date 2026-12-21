# agentbox

Isolated per-project environments for AI agents on rootless Podman, with
options for desktop environments and GPU acceleration.

Status: early and untested. Today it supports one environment type, a
GPU-accelerated KDE Plasma desktop streamed to your browser, built on
[Selkies](https://github.com/selkies-project/docker-selkies-egl-desktop).
Headless environments and other desktops are planned.

## Requirements

- Podman (rootless) on Linux, or Podman with a `podman machine` on macOS
- For GPU acceleration on Linux: NVIDIA Container Toolkit with a CDI spec
  (`nvidia-ctk cdi list` should show `nvidia.com/gpu=all`)
- The script runs on the bash 3.2 that ships with macOS

The GPU is detected automatically; set `AGENTBOX_GPU=none` to run without
one, or to a device name to choose it yourself.

### macOS (untested)

The script avoids Linux-only commands and is intended to work with Podman
and krunkit on Apple Silicon, but none of this has been run on a Mac yet.
Known open questions:

- whether the Selkies base image is published for arm64
- whether the desktop gets useful GPU acceleration from krunkit's `/dev/dri`
  (expect software rendering until shown otherwise; there is no NVIDIA path)
- whether `--bind lan` / `--bind tailscale` publish correctly through the
  podman machine's port forwarding
- shared folders must live somewhere the podman machine can see; the default
  under your home directory is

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

## Storage

Each project has a private home volume. To exchange files with the host or
with other projects, mount folders that live on the host:

```bash
./agentbox up alpha --mount assets                 # shared folder "assets"
./agentbox up beta  --mount assets --mount refs:ro # same folder, plus a read-only one
./agentbox up gamma --mount ~/Pictures/renders:/data/renders
./agentbox shares                                  # list shared folders and users
```

`--mount` takes `SRC[:DEST][:ro]` and can be repeated:

| Part | Meaning |
|---|---|
| `NAME` | A shared folder at `~/agentbox-shares/NAME` on the host, created on first use, mounted at `/mnt/NAME` |
| `/host/path` | Any existing host folder, mounted at `/mnt/<folder name>` |
| `:DEST` | Mount at this absolute path inside the container instead |
| `:ro` | Read-only for this project |

Give the same name or path to several projects to share it. From the host,
just use the folder: files belong to your own user, because every container
maps your user onto its `ubuntu` user. Change the shared-folder location
with `AGENTBOX_SHARES`.

Nothing coordinates concurrent writes, so two agents editing the same file
will overwrite each other. Mounts are fixed when a container is created; to
change them, `agentbox rm <project>` and `up` again.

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
  host is mounted unless you pass a folder or `--mount` to `up`.
- Anything you mount is writable by that project unless you add `:ro`, and
  a shared folder is a path between otherwise separate projects.
- The desktop is reachable from this machine only by default, with a
  generated password stored in `~/.config/agentbox/`. See "Remote access".
- Network egress is not restricted.
- Sharing the GPU gives the container access to the host's NVIDIA driver.
