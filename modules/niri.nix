{
  config,
  lib,
  pkgs,
  pkgsUnstable,
  ...
}: let
  dms = pkgsUnstable.dux-shell;
  secureDmsLock = pkgs.writeShellScript "secure-dms-lock" ''
    set -eu
    ${dms}/bin/dms ipc call lock lock
    until [ "$(${dms}/bin/dms ipc call lock isLocked)" = true ]; do
      ${pkgs.coreutils}/bin/sleep 0.1
    done
  '';
  lockScreen = pkgs.writeShellApplication {
    name = "lock-screen";
    runtimeInputs = [pkgs.coreutils];
    text = ''
      # Wait for the compositor's lock acknowledgement before releasing swayidle's sleep inhibitor.
      if timeout 3 ${secureDmsLock}; then
        exit 0
      fi

      exec /usr/bin/swaylock --daemonize
    '';
  };
  lockCommand = "${lockScreen}/bin/lock-screen";
  lockSettings = {
    customPowerActionLock = "";
    loginctlLockIntegration = true;
    lockBeforeSuspend = true;
    lockPamPath = "${config.xdg.stateHome}/dms/pam/host-password";
    lockPamExternallyManaged = true;
    lockScreenFontFamily = "Noto Sans";
    lockScreenWallpaperPath = "${config.home.homeDirectory}/Documents/ISS064-E-29444.JPG";
    lockScreenBlurStrength = 35;
    lockScreenScrimOpacity = 45;
    lockDateFormat = "dddd, d MMMM";
    lockScreenWidgetInstances = [
      {
        id = "lock_clock";
        widgetType = "desktopClock";
        enabled = true;
        config = {
          style = "digital";
          fontFamily = "Noto Sans";
          weight = 400;
          twoTone = false;
          transparency = 0;
          showDate = true;
          showDigitalSeconds = false;
          autoPosition = true;
        };
      }
      {
        id = "lock_auth";
        widgetType = "lockAuth";
        enabled = true;
        config = {
          style = "pill";
          profileVisibility = "never";
          passwordVisibility = "always";
        };
      }
      {
        id = "lock_status";
        widgetType = "lockStatus";
        enabled = true;
        config = {
          showMediaPlayer = false;
          showWeather = false;
          background = false;
        };
      }
      {
        id = "lock_notifications";
        widgetType = "lockNotifications";
        enabled = false;
      }
      {
        id = "lock_power";
        widgetType = "lockPower";
        enabled = true;
        config.shape = "round";
      }
    ];
  };
  lockSettingsFile = pkgs.writeText "dms-lock-settings.json" (builtins.toJSON lockSettings);
  prepareLockPam = pkgs.writeShellApplication {
    name = "prepare-dms-lock-pam";
    runtimeInputs = [pkgs.gawk pkgs.patchelf];
    text = ''
      source=$(${dms}/bin/dms auth resolve-lock --quiet)
      destination="${config.xdg.stateHome}/dms/pam/host-password"
      temporary=$(mktemp "$(dirname "$destination")/host-password.XXXXXX")
      trap 'rm -f "$temporary"' EXIT

      modules="${config.xdg.stateHome}/dms/pam/host-modules"
      install -d -m 700 "$modules"
      while IFS= read -r module; do
        if [ -r "/usr/lib64/security/$module" ]; then
          install -m 600 "/usr/lib64/security/$module" "$modules/$module"
          # Keep host dependency lookup local to PAM, without changing Qt's library paths.
          patchelf --force-rpath --set-rpath /usr/lib64 "$modules/$module"
        fi
      done < <(awk '{ for (i = 1; i <= NF; i++) if ($i ~ /^pam_[[:alnum:]_]+[.]so$/ && !seen[$i]++) print $i }' "$source")

      awk -v module_dir="$modules" '
        {
          for (i = 1; i <= NF; i++) {
            if ($i ~ /^pam_[[:alnum:]_]+[.]so$/) {
              module = module_dir "/" $i
              if (system("test -r " module) == 0) {
                $i = module
              } else if ($1 == "auth") {
                print "Missing host PAM module: " module > "/dev/stderr"
                exit 1
              }
            }
          }
          print
        }
      ' "$source" > "$temporary"
      chmod 600 "$temporary"
      mv "$temporary" "$destination"
    '';
  };
  migrateLockSettings = pkgs.writeShellApplication {
    name = "migrate-dms-lock-settings";
    runtimeInputs = [pkgs.jq];
    text = ''
      marker="${config.xdg.stateHome}/dms/native-lock-v1"
      if [ -e "$marker" ]; then
        exit 0
      fi

      settings="${config.xdg.configHome}/dms/settings.json"
      temporary=$(mktemp "$(dirname "$settings")/settings.XXXXXX")
      trap 'rm -f "$temporary"' EXIT
      jq --slurpfile lock ${lockSettingsFile} '. + $lock[0]' "$settings" > "$temporary"
      chmod 600 "$temporary"
      mv "$temporary" "$settings"
      touch "$marker"
    '';
  };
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
  dmsSettings = pkgs.writeText "dms-settings.json" (builtins.toJSON ({
      configVersion = 52;
      fontFamily = "Noto Sans";
      displayFontFamily = "Noto Sans";
      currentThemeName = "blue";
      clockFormat = "24h";
      clockDateFormat = "ddd d MMM";
      weatherEnabled = false;
      generateThemeAtStartup = false;
      acMonitorTimeout = 0;
      acLockTimeout = 0;
      acSuspendTimeout = 0;
      batteryMonitorTimeout = 0;
      batteryLockTimeout = 0;
      batterySuspendTimeout = 0;
      barConfigs = [
        {
          id = "default";
          name = "Main Bar";
          enabled = true;
          position = 0;
          screenPreferences = ["all"];
          leftWidgets = ["launcherButton" "workspaceSwitcher" "focusedWindow"];
          centerWidgets = ["clock"];
          rightWidgets = ["systemTray" "sysmon" "notificationButton" "battery" "controlCenterButton"];
          spacing = 4;
          innerPadding = 4;
          widgetPadding = 8;
          transparency = 0.96;
          widgetStyle = "pills";
          attachToScreenEdge = false;
          visible = true;
          autoHide = false;
        }
      ];
    }
    // lockSettings));
  dmsSession = pkgs.writeText "dms-session.json" (builtins.toJSON {
    isLightMode = false;
    wallpaperPath = "${config.home.homeDirectory}/Documents/ISS064-E-29444.JPG";
    nightModeAutoEnabled = true;
    nightModeAutoMode = "location";
    nightModeTemperature = 3500;
    nightModeHighTemperature = 6500;
    nightModeUseIPLocation = false;
    nightModeLocationName = "Antwerp";
    latitude = 51.2;
    longitude = 4.4;
  });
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
      image = "${config.home.homeDirectory}/Documents/ISS064-E-29444.JPG";
      scaling = "fill";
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

  home.packages = [dms pkgs.noto-fonts];

  # DMS saves UI preferences itself, so seed writable files instead of store symlinks.
  home.activation.seedDms = lib.hm.dag.entryBetween ["reloadSystemd"] ["writeBoundary"] ''
    run install -d -m 700 "${config.xdg.configHome}/dms" "${config.xdg.stateHome}/dms"
    if [ ! -e "${config.xdg.configHome}/dms/settings.json" ]; then
      run install -m 600 ${dmsSettings} "${config.xdg.configHome}/dms/settings.json"
    fi
    if [ ! -e "${config.xdg.stateHome}/dms/session.json" ]; then
      run install -m 600 ${dmsSession} "${config.xdg.stateHome}/dms/session.json"
    fi
    run ${migrateLockSettings}/bin/migrate-dms-lock-settings
  '';

  systemd.user.services.dms = {
    Unit = {
      Description = "DMS desktop shell";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
      Before = ["tray.target"];
      ConditionEnvironment = "WAYLAND_DISPLAY";
    };
    Service = {
      Type = "notify";
      NotifyAccess = "main";
      ExecStartPre = "${prepareLockPam}/bin/prepare-dms-lock-pam";
      ExecStart = "${dms}/bin/dms run --session";
      ExecReload = "${pkgs.coreutils}/bin/kill -USR1 $MAINPID";
      Environment = ["QT_QPA_PLATFORM=wayland" "QS_DISABLE_CRASH_HANDLER=1"];
      Restart = "on-failure";
      RestartSec = 2;
      RestartForceExitStatus = "TEMPFAIL";
      SuccessExitStatus = "TEMPFAIL";
      TimeoutStartSec = 90;
      TimeoutStopSec = 10;
    };
    Install.WantedBy = ["graphical-session.target"];
  };

  # Niri config
  xdg.configFile."niri/config.kdl".text = ''
    prefer-no-csd

    switch-events {
        lid-close { spawn "${lockCommand}"; }
    }

    input {
        keyboard {
            xkb {
                layout "us"
                options "caps:escape"
            }
        }
        touchpad {
            dwt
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
        Mod+D { spawn "${dms}/bin/dms" "ipc" "call" "spotlight" "toggle"; }
        Mod+Shift+P { spawn "${dms}/bin/dms" "ipc" "call" "powermenu" "toggle"; }
        Mod+C { spawn "${dms}/bin/dms" "ipc" "call" "control-center" "toggle"; }
        Mod+N { spawn "${dms}/bin/dms" "ipc" "call" "notifications" "toggle"; }
        Mod+Escape { spawn "${lockCommand}"; }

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
