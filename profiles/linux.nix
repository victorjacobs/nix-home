{
  config,
  pkgs,
  ...
}: {
  imports = [
    ../modules/niri.nix
  ];

  targets.genericLinux.enable = true;

  programs = {
    codex.enable = true;
    vscode.enable = true;
    chromium.enable = true;
    vicinae.enable = true;
  };

  # Microsoft's VS Code package has an unfree licence.
  nixpkgs.config.allowUnfree = true;

  # Fix the default launcher to not go through dbus
  xdg.dataFile."applications/com.mitchellh.ghostty.desktop".source = pkgs.runCommand "ghostty-desktop-no-dbus" {} ''
    ${pkgs.gnused}/bin/sed \
      's/^DBusActivatable=true/DBusActivatable=false/' \
      ${config.programs.ghostty.package}/share/applications/com.mitchellh.ghostty.desktop \
      > "$out"
  '';

  # Fastmail shows wrong icon in taskbar
  xdg.dataFile."applications/com.fastmail.Fastmail.desktop".source = "${pkgs.fastmail-desktop}/share/applications/fastmail.desktop";

  home.packages = with pkgs; [
    _1password-gui
    fastmail-desktop
    remmina
  ];
}
