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

`modules/niri.nix` manages the Linux desktop's Tokyo Night styling, Waybar,
launcher, notifications, screen locker, idle behavior, and wallpaper service.
Closing the lid or suspending locks the session. After 3 minutes idle the panel
dims to at most 10%, after 5 minutes it locks, and after 10 minutes the screens
turn off. Activity restores the previous brightness and wakes the screens.
Waybar's eye button temporarily inhibits idle dimming and locking; lid-close
and suspend locking still apply. Lock manually with `Mod+Escape` or the bar's
lock button, and adjust brightness with the brightness keys or bar scrolling.
Click the battery for charge details, power profiles, lock/suspend, and session
controls (`Mod+Shift+P` also opens this menu). Restart, shutdown, and logout ask
for confirmation. The leaf/scales/bolt icon cycles power profiles through the
host's PowerProfiles D-Bus service (including Fedora's `tuned-ppd`). Audio,
network, and Bluetooth icons open the existing KDE settings panels; right-click
volume to mute, or the battery to open power settings.

On generic Linux, install `swaylock`, `brightnessctl`, and `niri` through the
host distribution. The settings shortcuts use the host's KDE `systemsettings`,
and battery details use `upower`. The configuration uses their `/usr/bin` executables to keep
host PAM authentication and backlight permissions working. Home Manager installs
`swayidle` and `swaybg`. The wallpaper uses
`~/Documents/ISS064-E-29444.JPG`; keep that image in place or change the path in
`systemd.user.services.niri-wallpaper.Service.ExecStart`.
The wallpaper and idle services follow `graphical-session.target`.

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
