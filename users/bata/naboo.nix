{...}: {
  imports = [./base.nix];

  features.home = {
    apps.editor.nixvim.enable = true;
    cli = {
      sh.enable = true;
      zoxide.enable = true;
      git.enable = true;
    };
  };
}
