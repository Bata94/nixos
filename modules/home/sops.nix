{
  config,
  inputs,
  ...
}: {
  imports = [inputs.sops-nix.homeManagerModules.sops];

  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    defaultSopsFormat = "yaml";
    validateSopsFiles = false;

    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

    secrets = {
      bata_ssh_key.path = "${config.home.homeDirectory}/.ssh/id_bata_master";
      "software_pw/google" = {};
      "software_pw/github" = {};
    };
  };
}
