{pkgs, ...}: {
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
      border-radius = 10;
      default-timeout = 5000;
    };
  };

  # App launcher (Mod + D)
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        terminal = "ghostty";
        font = "monospace:size=12";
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
    settings = {
      mainBar = {
        layer = "top";
        position = "top";
        height = 32;
        modules-left = ["niri/workspaces"];
        modules-center = ["clock"];
        modules-right = ["pulseaudio" "network" "battery" "tray"];

        clock = {
          format = "{:%a %d/%m  %H:%M}";
        };
        battery = {
          format = "{icon} {capacity}%";
          format-icons = ["" "" "" "" ""];
        };
        network = {
          format-wifi = " {essid}";
          format-disconnected = "Disconnected";
        };
        pulseaudio = {
          format = " {volume}%";
          format-muted = "Muted";
          on-click = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
        };
      };
    };
    style = ''
      * {
        font-family: monospace;
        font-size: 13px;
        border: none;
      }
      window#waybar {
        background: rgba(26, 27, 38, 0.85);
        color: #c0caf5;
      }
      #workspaces button {
        padding: 0 8px;
        color: #565f89;
      }
      #workspaces button.active {
        color: #7aa2f7;
      }
      #clock, #battery, #network, #pulseaudio, #tray {
        padding: 0 10px;
      }
    '';
  };

  # Niri config
  xdg.configFile."niri/config.kdl".text = ''
    prefer-no-csd

    spawn-at-startup "waybar"
    spawn-at-startup "swaybg" "-i" "/home/vjacobs/Documents/ISS064-E-29444.JPG" "-m" "fill"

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
        gaps 10
        center-focused-column "never"

        preset-column-widths {
            proportion 0.33333
            proportion 0.5
            proportion 0.66667
        }
        default-column-width { proportion 0.5; }

        focus-ring {
            width 2
            active-color "#7aa2f7"
            inactive-color "#414868"
        }
    }

    window-rule {
        geometry-corner-radius 10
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
        Mod+Escape { spawn "swaylock" "-f" "-c" "1a1b26"; }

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
        XF86MonBrightnessUp  allow-when-locked=true { spawn "brightnessctl" "set" "5%+"; }
        XF86MonBrightnessDown allow-when-locked=true { spawn "brightnessctl" "set" "5%-"; }
    }
  '';
}
