{
  config,
  pkgs,
  ...
}: let
  lockCommand = "/usr/bin/swaylock --daemonize";
  dimScreen = pkgs.writeShellScript "dim-screen" ''
    set -eu
    current=$(/usr/bin/brightnessctl --class=backlight get)
    maximum=$(/usr/bin/brightnessctl --class=backlight max)
    target=$((maximum / 10))
    if [ "$current" -lt "$target" ]; then
      target=$current
    fi
    /usr/bin/brightnessctl --class=backlight --save set "$target"
  '';
  restoreBrightness = "/usr/bin/brightnessctl --class=backlight --restore";
  powerMenu = pkgs.writeShellApplication {
    name = "niri-power-menu";
    runtimeInputs = [pkgs.fuzzel pkgs.libnotify];
    text = ''
      capacity="?"
      status="Unknown"
      for battery in /sys/class/power_supply/*; do
        read -r supply_type < "$battery/type"
        if [ "$supply_type" = "Battery" ]; then
          read -r capacity < "$battery/capacity"
          read -r status < "$battery/status"
          break
        fi
      done

      profile=$(/usr/bin/busctl --system get-property \
        net.hadess.PowerProfiles /net/hadess/PowerProfiles \
        net.hadess.PowerProfiles ActiveProfile 2>/dev/null) || profile="unavailable"
      profile=''${profile#s \"}
      profile=''${profile%\"}

      choice=$(printf '%s\n' "Power profile" "Battery details" "Lock" "Suspend" "Power settings" "Log out" "Restart" "Shut down" |
        fuzzel --dmenu --prompt "Power · $capacity% $status · $profile > " --width 58 --lines 8) || exit 0

      case "$choice" in
        "Power profile")
          selected=$(printf '%s\n' power-saver balanced performance |
            fuzzel --dmenu --prompt "Profile · $profile > " --lines 3) || exit 0
          case "$selected" in
            power-saver|balanced|performance)
              if ! /usr/bin/busctl --system set-property \
                net.hadess.PowerProfiles /net/hadess/PowerProfiles \
                net.hadess.PowerProfiles ActiveProfile s "$selected"; then
                notify-send --urgency=critical "Power profile" "Could not change the power profile."
              fi
              ;;
          esac
          ;;
        "Battery details")
          devices=$(/usr/bin/upower --enumerate)
          while IFS= read -r device; do
            case "$device" in
              */battery_*)
                /usr/bin/upower --show-info "$device" |
                  fuzzel --dmenu --prompt "Battery details > " --width 65 --lines 22 || true
                break
                ;;
            esac
          done <<< "$devices"
          ;;
        "Lock") ${lockCommand} ;;
        "Suspend") ${lockCommand} && /usr/bin/systemctl suspend ;;
        "Power settings") /usr/bin/systemsettings kcm_powerdevilprofilesconfig ;;
        "Log out"|"Restart"|"Shut down")
          confirmation=$(printf '%s\n' Cancel "$choice" |
            fuzzel --dmenu --prompt "$choice? > " --lines 2) || exit 0
          [ "$confirmation" = "$choice" ] || exit 0
          case "$choice" in
            "Log out") /usr/bin/niri msg action quit --skip-confirmation ;;
            "Restart") /usr/bin/systemctl reboot ;;
            "Shut down") /usr/bin/systemctl poweroff ;;
          esac
          ;;
      esac
    '';
  };
in {
  services.swayidle = {
    enable = true;
    systemdTargets = ["graphical-session.target"];
    events = {
      before-sleep = lockCommand;
      lock = lockCommand;
      after-resume = "/usr/bin/niri msg action power-on-monitors";
    };
    timeouts = [
      {
        timeout = 180;
        command = "${dimScreen}";
        resumeCommand = restoreBrightness;
      }
      {
        timeout = 300;
        command = lockCommand;
      }
      {
        timeout = 600;
        command = "/usr/bin/niri msg action power-off-monitors";
        resumeCommand = "/usr/bin/niri msg action power-on-monitors";
      }
    ];
  };

  programs.swaylock = {
    enable = true;
    # Use the distribution's PAM integration on generic Linux.
    package = null;
    settings = {
      color = "1a1b26";
      font = "Noto Sans";
      font-size = 22;
      indicator-radius = 80;
      indicator-thickness = 6;
      inside-color = "24283bee";
      ring-color = "7aa2f7";
      key-hl-color = "9ece6a";
      bs-hl-color = "e0af68";
      inside-wrong-color = "24283b";
      ring-wrong-color = "f7768e";
      inside-ver-color = "24283b";
      ring-ver-color = "bb9af7";
      text-color = "c0caf5";
      line-uses-inside = true;
      separator-color = "00000000";
      show-failed-attempts = true;
    };
  };

  systemd.user.services.niri-wallpaper = {
    Unit = {
      Description = "Niri wallpaper";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
      ConditionEnvironment = "WAYLAND_DISPLAY";
    };
    Service = {
      ExecStart = "${pkgs.swaybg}/bin/swaybg -c 1a1b26 -i ${config.home.homeDirectory}/Documents/ISS064-E-29444.JPG -m fill";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install.WantedBy = ["graphical-session.target"];
  };

  # Night yellow mode (Antwerp coords)
  services.wlsunset = {
    enable = true;
    latitude = "51.2";
    longitude = "4.4";
    temperature = {
      day = 6500;
      night = 3500;
    };
  };

  # Notifications
  services.mako = {
    enable = true;
    settings = {
      background-color = "#1a1b26ee";
      text-color = "#c0caf5";
      border-color = "#7aa2f7";
      border-radius = 12;
      border-size = 2;
      padding = "14";
      margin = "12";
      font = "Noto Sans 11";
      width = 360;
      anchor = "top-right";
      "urgency=critical" = {
        border-color = "#f7768e";
        default-timeout = 0;
      };
      default-timeout = 5000;
    };
  };

  # App launcher (Mod + D)
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        terminal = "ghostty";
        font = "Noto Sans:size=12";
        width = 40;
        lines = 10;
        layer = "overlay";
      };
      colors = {
        background = "1a1b26ee";
        text = "c0caf5ff";
        match = "7aa2f7ff";
        selection = "292e42ff";
        selection-text = "c0caf5ff";
        border = "7aa2f7ff";
      };
      border = {
        width = 2;
        radius = 10;
      };
    };
  };

  # Top bar
  programs.waybar = {
    enable = true;
    systemd = {
      enable = true;
      targets = ["graphical-session.target"];
    };
    settings = {
      mainBar = {
        margin = "8 10 0 10";
        spacing = 4;
        layer = "top";
        position = "top";
        height = 32;
        modules-left = ["custom/launcher" "niri/workspaces" "niri/window"];
        modules-center = ["clock"];
        modules-right = ["cpu" "memory" "idle_inhibitor" "backlight" "pulseaudio" "network" "bluetooth" "power-profiles-daemon" "battery" "tray" "custom/lock"];

        "custom/launcher" = {
          format = "";
          tooltip-format = "Applications · Mod+D";
          on-click = "${pkgs.fuzzel}/bin/fuzzel";
        };
        "niri/window" = {
          format = "{}";
          max-length = 24;
          separate-outputs = true;
        };
        cpu = {
          interval = 5;
          format = " {usage}%";
          tooltip-format = "CPU · {avg_frequency} GHz";
          on-click = "/usr/bin/systemsettings kcm_about-distro";
        };
        memory = {
          interval = 5;
          format = "{used:.1f}G";
          tooltip-format = "Memory · {used:.1f} / {total:.1f} GiB";
        };
        bluetooth = {
          format = "";
          format-disabled = "";
          format-connected = " {num_connections}";
          tooltip-format = "Bluetooth · {status}";
          tooltip-format-connected = "{device_enumerate}";
          tooltip-format-enumerate-connected = "{device_alias}";
          on-click = "/usr/bin/systemsettings kcm_bluetooth";
        };
        "power-profiles-daemon" = {
          format = "{icon}";
          format-icons = {
            default = "";
            power-saver = "";
            balanced = "";
            performance = "";
          };
          tooltip-format = "Power profile · {profile}\nClick to cycle profiles";
        };
        "niri/workspaces" = {
          format = "{index}";
        };
        idle_inhibitor = {
          format = "{icon}";
          format-icons = {
            activated = "";
            deactivated = "";
          };
          tooltip-format-activated = "Keep awake enabled";
          tooltip-format-deactivated = "Idle dimming and locking enabled";
        };
        backlight = {
          format = " {percent}%";
          on-scroll-up = "/usr/bin/brightnessctl --class=backlight set +5%";
          on-scroll-down = "/usr/bin/brightnessctl --class=backlight set 5%-";
        };
        "custom/lock" = {
          format = "";
          tooltip-format = "Lock · Mod+Escape";
          on-click = lockCommand;
        };
        tray.spacing = 10;
        clock = {
          format = "{:%a %d %b  ·  %H:%M}";
          tooltip-format = "<small>{calendar}</small>";
        };
        battery = {
          states = {
            warning = 25;
            critical = 10;
          };
          on-click = "${powerMenu}/bin/niri-power-menu";
          on-click-right = "/usr/bin/systemsettings kcm_powerdevilprofilesconfig";
          interval = 15;
          format-charging = " {capacity}%";
          tooltip-format = "{timeTo} · {power:.1f} W";
          format = "{icon} {capacity}%";
          format-icons = ["" "" "" "" ""];
        };
        network = {
          on-click = "/usr/bin/systemsettings kcm_networkmanagement";
          max-length = 18;
          format-wifi = " {essid}";
          format-ethernet = " Wired";
          format-disconnected = " Offline";
          tooltip-format-wifi = "{essid} · {signalStrength}%\n{ipaddr}";
        };
        pulseaudio = {
          format = " {volume}%";
          format-muted = "Muted";
          on-click = "/usr/bin/systemsettings kcm_pulseaudio";
          on-click-right = "/usr/bin/wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
          scroll-step = 5;
          tooltip-format = "{desc} · {volume}%\nClick: audio settings · Right-click: mute";
        };
      };
    };
    style = ''
      * {
        font-family: "Noto Sans", "Font Awesome 7 Free", "Font Awesome 7 Brands", sans-serif;
        font-size: 13px;
        font-weight: 500;
        border: none;
        min-height: 0;
      }
      window#waybar {
        background: rgba(26, 27, 38, 0.94);
        color: #c0caf5;
        border: 1px solid #414868;
        border-radius: 12px;
      }
      #workspaces button {
        padding: 0 10px;
        margin: 4px 2px;
        border-radius: 8px;
        color: #a9b1d6;
      }
      #workspaces button.active {
        background: #7aa2f7;
        color: #1a1b26;
      }
      #workspaces button:hover {
        background: #414868;
        color: #c0caf5;
      }
      #clock, #battery, #network, #pulseaudio, #tray,
      #backlight, #idle_inhibitor, #custom-lock, #cpu, #memory,
      #bluetooth, #power-profiles-daemon, #custom-launcher, #window {
        padding: 0 10px;
        margin: 4px 0;
        border-radius: 8px;
      }
      #custom-launcher { background: #292e42; color: #7aa2f7; margin-left: 4px; }
      #window { color: #a9b1d6; font-size: 12px; }
      #cpu, #memory { color: #a9b1d6; padding: 0 6px; }
      #bluetooth { color: #7aa2f7; }
      #power-profiles-daemon { color: #9ece6a; }
      #clock { color: #bb9af7; }
      #backlight { color: #e0af68; }
      #pulseaudio { color: #7dcfff; }
      #battery.charging { color: #9ece6a; }
      #battery.warning { color: #e0af68; }
      #battery.critical { background: #f7768e; color: #1a1b26; }
      #network.disconnected { color: #f7768e; }
      #idle_inhibitor.activated { background: #e0af68; color: #1a1b26; }
      #custom-lock { color: #7aa2f7; margin-right: 4px; }
      tooltip {
        background: #24283b;
        border: 1px solid #414868;
        border-radius: 10px;
      }
    '';
  };

  # Niri config
  xdg.configFile."niri/config.kdl".text = ''
    prefer-no-csd


    switch-events {
        lid-close { spawn "/usr/bin/swaylock" "--daemonize"; }
    }

    input {
        keyboard {
            xkb {
                layout "us"
                options "caps:escape"
            }
        }
        touchpad {
            tap
            natural-scroll
        }
    }

    output "eDP-1" {
        scale 1.75
    }

    layout {
        gaps 12
        center-focused-column "never"

        preset-column-widths {
            proportion 0.33333
            proportion 0.5
            proportion 0.66667
        }
        default-column-width { proportion 0.5; }

        focus-ring {
            width 2
            active-gradient from="#7aa2f7" to="#bb9af7" angle=45
            inactive-color "#414868"
        }

        shadow {
            on
            softness 30
            spread 3
            offset x=0 y=5
            color "#00000060"
        }

        insert-hint {
            color "#7aa2f780"
        }
    }

    window-rule {
        geometry-corner-radius 12
        clip-to-geometry true
    }

    window-rule {
      match app-id="^ghostty"
      opacity 0.9

      background-effect {
          blur true
      }
    }

    binds {
        Mod+Shift+Slash { show-hotkey-overlay; }

        Mod+T { spawn "ghostty"; }
        Mod+D { spawn "fuzzel"; }
        Mod+Shift+P { spawn "${powerMenu}/bin/niri-power-menu"; }
        Mod+Escape { spawn "/usr/bin/swaylock" "--daemonize"; }

        Mod+Q { close-window; }
        Mod+O { toggle-overview; }
        Mod+F { maximize-column; }
        Mod+R { switch-preset-column-width; }
        Mod+V { toggle-window-floating; }

        Mod+Left  { focus-column-left; }
        Mod+Right { focus-column-right; }
        Mod+H     { focus-column-left; }
        Mod+L     { focus-column-right; }
        Mod+J     { focus-workspace-down; }
        Mod+K     { focus-workspace-up; }

        Mod+Ctrl+H { move-column-left; }
        Mod+Ctrl+L { move-column-right; }
        Mod+Ctrl+J { move-column-to-workspace-down; }
        Mod+Ctrl+K { move-column-to-workspace-up; }

        Print { screenshot; }
        Mod+Shift+S { screenshot; }
        Mod+Shift+E { quit; }

        XF86AudioRaiseVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%+"; }
        XF86AudioLowerVolume allow-when-locked=true { spawn "wpctl" "set-volume" "@DEFAULT_AUDIO_SINK@" "5%-"; }
        XF86AudioMute        allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }
        XF86MonBrightnessUp  allow-when-locked=true { spawn "/usr/bin/brightnessctl" "--class=backlight" "set" "5%+"; }
        XF86MonBrightnessDown allow-when-locked=true { spawn "/usr/bin/brightnessctl" "--class=backlight" "set" "5%-"; }
    }
  '';
}
