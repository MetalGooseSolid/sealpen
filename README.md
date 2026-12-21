# podbox

A simple, opinionated Podman wrapper for sandboxing, built mainly for
running AI agents.

podbox gives each project its own isolated environment on rootless Podman,
either a GPU-accelerated desktop or a headless shell, with one command each
to create it, enter it, share storage with it, and tear it down.

Status: early. Headless environments, tools, GPU pass-through and shared
storage have been verified on a Linux host; the desktop profile and macOS
are not yet verified.

## Profiles

Each project picks a profile, the kind of environment it gets:

| Profile | What you get | How you use it |
|---|---|---|
| `kde` (default) | GPU-accelerated KDE Plasma desktop with Firefox and Chrome, built on [Selkies](https://github.com/selkies-project/docker-selkies-egl-desktop) | Open the printed URL in a browser |
| `headless` | A plain Ubuntu shell environment for command-line agents | `podbox shell <project>` |

A profile is a folder under `profiles/` with a `Containerfile` and a
`profile.conf`; `podbox profiles` lists them.

## Requirements

- Podman (rootless) on Linux, or Podman with a `podman machine` on macOS
- For GPU acceleration on Linux: NVIDIA Container Toolkit with a CDI spec
  (`nvidia-ctk cdi list` should show `nvidia.com/gpu=all`)
- The script runs on the bash 3.2 that ships with macOS

The GPU is detected automatically; set `PODBOX_GPU=none` to run without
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
./podbox build                                  # build the base images
./podbox tools                                  # list available tools

# A desktop agent
./podbox set studio blender claude-desktop
./podbox up studio                              # prints URL and login

# A headless agent working on a host folder
./podbox set api claude-code
./podbox up api ~/code/api --profile headless
./podbox shell api                              # interactive shell
./podbox shell api claude --version             # or run one command
```

For a desktop, open the printed URL, accept the self-signed certificate,
and log in. The profile is remembered per project, so later `up` calls
don't need `--profile`.

## Managing environments

| Command | What it does |
|---|---|
| `podbox ls` | List environments, their profiles and ports |
| `podbox shell <project> [cmd...]` | Open a shell or run a command inside one |
| `podbox url <project>` | Show how to reach it again |
| `podbox stop <project>` | Stop it, keeping everything |
| `podbox rm <project>` | Remove the container, keeping the home volume |
| `podbox purge <project>` | Delete container, image, home volume and settings |

## Storage

Each project has a private home volume. To exchange files with the host or
with other projects, mount folders that live on the host:

```bash
./podbox up alpha --mount assets                 # shared folder "assets"
./podbox up beta  --mount assets --mount refs:ro # same folder, plus a read-only one
./podbox up gamma --mount ~/Pictures/renders:/data/renders
./podbox shares                                  # list shared folders and users
```

`--mount` takes `SRC[:DEST][:ro]` and can be repeated:

| Part | Meaning |
|---|---|
| `NAME` | A shared folder at `~/podbox-shares/NAME` on the host, created on first use, mounted at `/mnt/NAME` |
| `/host/path` | Any existing host folder, mounted at `/mnt/<folder name>` |
| `:DEST` | Mount at this absolute path inside the container instead |
| `:ro` | Read-only for this project |

Give the same name or path to several projects to share it. From the host,
just use the folder: files belong to your own user, because every container
maps your user onto its `ubuntu` user. Change the shared-folder location
with `PODBOX_SHARES`.

Nothing coordinates concurrent writes, so two agents editing the same file
will overwrite each other. Mounts are fixed when a container is created; to
change them, `podbox rm <project>` and `up` again.

## Remote access

Desktop profiles only. `up` takes `--bind` to choose who can reach a desktop, and `--port` to fix
the host port instead of picking a free one:

```bash
./podbox up myproject --bind tailscale
./podbox up myproject --bind lan,tailscale --port 31000
```

| `--bind` | Reachable from |
|---|---|
| `localhost` | This machine only (default) |
| `lan` | The local network, via this machine's LAN address |
| `tailscale` | Your tailnet, via this machine's Tailscale address |
| `all` | Every interface: LAN, Tailscale and anything else |
| an IPv4 address | That address only |

Combine values with commas. Set `PODBOX_BIND` to change the default.
Both options apply when a container is created; to change them, run
`podbox rm <project>` and `up` again. `lan` records the address at that
moment, so recreate the container if your LAN address changes.

## Tools

Each project gets its own image: the base plus the tools you choose.

- Named tools are install scripts in `tools/`, run as root at build time.
  Add your own as `tools/<name>.sh`.
- `apt:<package>` installs any package from the Ubuntu archive.
- A tool script can limit itself to certain profiles with a
  `# profiles: kde` comment near the top; `claude-desktop` does.

After changing a project's tools, apply them with
`podbox rm <project> && podbox up <project>`. The home volume carries over.

## Isolation notes

- Each project has its own container and home volume; nothing from your
  host is mounted unless you pass a folder or `--mount` to `up`.
- Anything you mount is writable by that project unless you add `:ro`, and
  a shared folder is a path between otherwise separate projects.
- The desktop is reachable from this machine only by default, with a
  generated password stored in `~/.config/podbox/`. See "Remote access".
- Network egress is not restricted.
- The `headless` profile gives its user passwordless `sudo` inside the
  container so agents can install packages.
- Sharing the GPU gives the container access to the host's NVIDIA driver.
