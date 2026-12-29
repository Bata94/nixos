{
  inputs,
  pkgs,
  ...
}: {
  imports = [
    ./base.nix
    ../../modules/home/sops.nix
    inputs.nix-colors.homeManagerModules.default
  ];

  colorScheme = inputs.nix-colors.colorSchemes.rose-pine;

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  home = {
    packages = with pkgs; [
      feh
      mpv
      kdePackages.okular
    ];
    sessionVariables = {
      SPAWNEDITOR = "exec ghostty -e nvim";
      TERM = "ghostty";
      BROWSER = "zen";
    };
  };

  xdg.mime.enable = true;
  xdg.mimeApps = {
    enable = true;
    associations.added = {
      "application/pdf" = ["okular.desktop"];
      "image/*" = ["feh.desktop"];
      "video/*" = ["mpv.desktop"];
      "video/png" = ["mpv.desktop"];
      "video/jpg" = ["mpv.desktop"];

      "application/x-extension-shtml" = ["zen.desktop"];
      "application/x-extension-xhtml" = ["zen.desktop"];
      "application/x-extension-html" = ["zen.desktop"];
      "application/x-extension-xht" = ["zen.desktop"];
      "application/x-extension-htm" = ["zen.desktop"];
      "x-scheme-handler/unknown" = ["zen.desktop"];
      "x-scheme-handler/mailto" = ["zen.desktop"];
      "x-scheme-handler/chrome" = ["zen.desktop"];
      "x-scheme-handler/about" = ["zen.desktop"];
      "x-scheme-handler/https" = ["zen.desktop"];
      "x-scheme-handler/http" = ["zen.desktop"];
      "application/xhtml+xml" = ["zen.desktop"];
      "application/json" = ["zen.desktop"];
      "text/plain" = ["zen.desktop"];
      "text/html" = ["zen.desktop"];
    };
    defaultApplications = {
      "application/pdf" = ["okular.desktop"];
      "image/*" = ["feh.desktop"];
      "video/*" = ["mpv.desktop"];
      "video/png" = ["mpv.desktop"];
      "video/jpg" = ["mpv.desktop"];

      "application/x-extension-shtml" = ["zen.desktop"];
      "application/x-extension-xhtml" = ["zen.desktop"];
      "application/x-extension-html" = ["zen.desktop"];
      "application/x-extension-xht" = ["zen.desktop"];
      "application/x-extension-htm" = ["zen.desktop"];
      "x-scheme-handler/unknown" = ["zen.desktop"];
      "x-scheme-handler/mailto" = ["zen.desktop"];
      "x-scheme-handler/chrome" = ["zen.desktop"];
      "x-scheme-handler/about" = ["zen.desktop"];
      "x-scheme-handler/https" = ["zen.desktop"];
      "x-scheme-handler/http" = ["zen.desktop"];
      "application/xhtml+xml" = ["zen.desktop"];
      "application/json" = ["zen.desktop"];
      "text/plain" = ["zen.desktop"];
      "text/html" = ["zen.desktop"];
    };
  };
}
