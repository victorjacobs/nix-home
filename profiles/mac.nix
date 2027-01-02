{pkgs, ...}: {
  programs.codex.enable = true;

  programs.ghostty.package = null;

  home.packages = with pkgs; [
    (writeShellScriptBin "zed" ''
      /Applications/Zed.app/Contents/MacOS/cli "$@"
    '')

    (writeShellScriptBin "code" ''
      /Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin/code "$@"
    '')
  ];
}
