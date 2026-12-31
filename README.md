# nix-home

The Home Manager profiles share their configuration in `home.nix` and
`modules/`, with extra modules selected per profile in `flake.nix`:

| Profile | System | User | Home |
| --- | --- | --- | --- |
| `vjacobs-mac` | `aarch64-darwin` | `victor` | `/Users/victor` |
| `vjacobs-linux` | `aarch64-linux` | `vjacobs` | `/home/vjacobs` |

`profiles/linux.nix` enables generic Linux integration and installs Ghostty and
VS Code through Home Manager. It also contains the Ghostty desktop-file workaround.
`profiles/mac.nix` provides launchers for the separately installed Zed and VS Code
apps. `programs.ghostty.settings` in `modules/ghostty.nix` applies to both profiles.
macOS sets `programs.ghostty.package = null` to keep its separately installed
Ghostty app while Home Manager manages the configuration.

Add shared programs and settings to `home.nix` or `modules/`. Add Linux laptop
settings to `profiles/linux.nix` and Mac settings to `profiles/mac.nix`. Home
Manager merges these modules, so a profile can add settings to a shared program
without copying its configuration. Additional machines can have their own entry
and module list in `flake.nix`.

From the repository, enter the development environment with `direnv allow`
(or `nix develop`). Both systems provide `nil`, `alejandra`, and `statix`.

Build the appropriate profile before activating it:

```bash
nix build .#homeConfigurations.vjacobs-linux.activationPackage
./result/activate
```

Use `vjacobs-mac` instead on macOS. Once Home Manager is installed, switch with
`home-manager switch --flake .#vjacobs-linux` (or `.#vjacobs-mac`). The shell's
`hm switch` function selects the profile for the current OS and expects this
checkout at `~/dev/nix-home`.

`nix flake check` builds the Home Manager profile for the current system.
`nix flake check --all-systems --no-build` evaluates both profiles and development
shells; building each profile requires a native machine or a suitable builder.
macOS app launchers for Zed and VS Code are installed only on macOS.

Codex is overlaid in `overlays/codex.nix` so it can be updated independently of
nixpkgs. The overlay supports Apple Silicon macOS (`aarch64-darwin`), Linux
arm64 (`aarch64-linux`), and Linux amd64 (`x86_64-linux`). The Home Manager
profiles target Apple Silicon macOS and Linux arm64.

To update it, change the version and update `hash` for each platform in
`releases`. Fetch each platform's `codex-package-<target>.tar.gz` archive with
`nix store prefetch-file --json <release-url>` and use the returned hashes.
Keep the complete package layout: daemon startup requires its manifest and
bundled tools, not just the CLI executable. Rebuild and switch the appropriate
profile after updating.

## Niri desktop

`modules/niri.nix` runs DMS for the bar, Control Center, launcher, notifications,
wallpaper, and night mode. DMS is packaged as `dux-shell` in the pinned unstable
nixpkgs input; the module installs it through Home Manager. The UI uses Noto Sans
and a dark blue theme. Click the battery for charge information and power profiles,
or the Control Center for audio devices, networking, Bluetooth, and brightness.
The bar includes workspace navigation, the active window, system monitoring,
notifications, and a tray.

- `Mod+D`: application launcher.
- `Mod+C`: Control Center.
- `Mod+N`: notification center.
- `Mod+Shift+P`: power menu.
- `Mod+Escape`: lock with DMS (swaylock is the fallback).

Home Manager seeds writable DMS settings and session files on first activation;
subsequent UI changes persist across `hm switch`. Initial defaults live in
`dmsSettings` and `dmsSession` in the module. To reset them, stop `dms.service`,
move `~/.config/dms/settings.json` and `~/.local/state/dms/session.json` aside,
run `hm switch`, and start `dms.service` again.
The initial wallpaper is `~/Documents/ISS064-E-29444.JPG`; DMS's settings can
change it. Night mode follows sunset in Antwerp, with a 3500 K night temperature.

DMS's native lock screen uses the Earth wallpaper, a dark overlay, a digital
clock and date, and a password field in Noto Sans. Notification content is hidden.
Its PAM stack is derived from Fedora's system configuration at service startup.
Private copies of the host PAM modules keep Fedora's privileged password helper
and load their host dependencies without changing DMS's Qt library paths.
A one-time migration applies this lock-screen layout to existing DMS settings;
later UI changes remain editable.

Swayidle continues to handle idle behavior.
Closing the lid or suspending locks the session. After 3 minutes idle the panel
dims to at most 10%, after 5 minutes it locks, and after 10 minutes the screens
turn off. Activity restores the previous brightness and wakes the screens.
DMS's own idle timers are initially disabled. Lid-close, idle, and manual locking
use a shared helper that waits for DMS to secure the compositor's lock surface
before allowing suspend. If DMS is unavailable, the helper falls back to Fedora's
swaylock with the wallpaper.
The Control Center's keep-awake control inhibits idle actions; lid-close and
suspend locking still apply.

On generic Linux, `swaylock`, `brightnessctl`, and `niri` must be installed through
the host distribution. Their `/usr/bin` executables keep host PAM authentication
and backlight permissions working. The DMS and idle services follow
`graphical-session.target`.

## Codex skills

Add skills under `modules/codex/skills/<skill-name>/SKILL.md`. Home Manager
links these into `~/.codex/skills` when you run the switch command above.
Other locally installed skills can coexist in that directory.

## tmux for remote Codex sessions

Run tmux on the remote machine so Codex keeps running when SSH disconnects:

```bash
ssh your-host
tmux new-session -A -s codex
codex
```

On reconnect, run `tmux new-session -A -s codex` again to attach to the existing
session. Use a different session name for each project. The tmux configuration
is shared by macOS and Linux through `home.nix`.

The prefix is the default `Ctrl-b`, followed by:

- `d`: detach, leaving the session running.
- `c`: new window in the current directory; `n` / `p`: next / previous window.
- `|` / `-`: split side by side / top and bottom; arrow keys: change pane.
- `z`: zoom or unzoom the current pane; `s`: choose a session.
- `[`: copy mode (`/` to search, `v` to select, `y` to copy, `q` to leave).
- `]`: paste the tmux buffer. System clipboard copying depends on terminal OSC 52 support.

Mouse scrolling and 100,000 lines of history are enabled. Failed panes remain
visible for inspection; use `tmux respawn-pane` to restart one or prefix `x` to
close it. tmux survives SSH disconnects, but not a remote reboot or a host policy
that kills processes on logout.
