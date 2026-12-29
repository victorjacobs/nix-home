{...}: {
  programs.ghostty = {
    enable = true;

    settings = {
      auto-update-channel = "stable";
      mouse-hide-while-typing = true;

      font-family = "MesloLGS NF";
      font-size = 13;
      font-thicken = true;

      background = "000000";
      foreground = "e5e5e5";
      cursor-color = "e5e5e5";
      split-divider-color = "444444";
      palette = [
        "2=00d700"
        "6=00aaaa"
        "10=00ff00"
        "14=00ffff"
      ];

      unfocused-split-opacity = 0.5;
      copy-on-select = false;
      confirm-close-surface = true;
      shell-integration = "zsh";
      shell-integration-features = "sudo";
      cursor-style = "block";
      cursor-style-blink = false;
      keybind = "super+k=clear_screen";
    };
  };
}
