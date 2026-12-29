{
  config,
  pkgs,
  ...
}: {
  targets.genericLinux.enable = true;

  programs = {
    vscode.enable = true;
    chromium.enable = true;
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

  home.packages = with pkgs; [
    _1password-gui
    fastmail-desktop
  ];
}
