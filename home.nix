{
  config,
  pkgs,
  pkgsUnstable,
  ...
}: {
  programs.home-manager.enable = true;

  imports = [
    ./modules/zsh.nix
    ./modules/neovim.nix
    ./modules/git.nix
    ./modules/ssh.nix
    ./modules/vim.nix
    ./modules/editorconfig.nix
    ./modules/ghostty.nix
    ./modules/tmux.nix
    ./modules/codex
  ];

  news.display = "silent";

  home = {
    packages = with pkgs; [
      nh
      ripgrep
      fzf
      jq
      yq-go
      eza
      diff-so-fancy
      tldr
      fx
      pkgsUnstable.codex
    ];

    # $PATH
    sessionPath = [
      "$HOME/bin"
      "$HOME/go/bin"
    ];

    # Environment variables
    sessionVariables = {
      GOPATH = "$HOME/go";
      SOPS_AGE_KEY_FILE = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    };

    stateVersion = "25.11";
  };
}
