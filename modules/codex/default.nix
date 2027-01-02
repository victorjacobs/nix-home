{
  config,
  lib,
  pkgsUnstable,
  ...
}: let
  codexPkgs = pkgsUnstable.extend (import ../../overlays/codex.nix);
in {
  config = lib.mkIf config.programs.codex.enable {
    programs.codex.package = lib.mkDefault codexPkgs.codex;

    home.file =
      {".codex/AGENTS.md".source = ./AGENTS.md;}
      // lib.mapAttrs' (name: _:
        lib.nameValuePair ".codex/skills/${name}" {
          # Codex follows skill directory links but skips symlinked SKILL.md files.
          source = ./skills + "/${name}";
        }) (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./skills));
  };
}
