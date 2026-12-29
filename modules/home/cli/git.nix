{
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.home.cli.git;
in {
  options.features.home.cli.git.enable = mkEnableOption "Enable Git";

  config = mkIf cfg.enable {
    programs = {
      delta = {
        enable = true;
        options = {
          navigate = true;
          line-numbers = true;
          side-by-side = false;
          theme = "Nord";
        };
      };
      git = {
        enable = true;
        settings = {
          user = {
            name = "bata94";
            email = "bastian.sievers@gmail.com";
          };
          branch.autosetuprebase = "always";
          merge.conflictStyle = "zdiff3";
        };
        ignores = [
          ".vim-bookmarks"
          "Session.vim"
          "tags"
          ".clang-format"
          ".ccls-cache"
        ];
      };
    };
  };
}
