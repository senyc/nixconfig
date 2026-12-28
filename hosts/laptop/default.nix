{
  inputs,
  outputs,
  host,
  ...
}: let
  utils = import ../../nix/utils.nix {inherit inputs outputs;};
  systemModules = [
    "unfreePackages"
    "disk"
    "general"
    "greetd"
    "keyring"
    "keepassxc"
    "network"
    "packages"
    "users"
    "containerization"
    "steam"
    "wayland"
    "pipewire"
    "stayProductive"
  ];
  userModules =
    [
      "unfreePackages"
      "firefox"
      "chromium"
      "cursor"
      "direnv"
      "waybar"
      "gh"
      "dev"
      "git"
      "foot"
      "packages"
      "scripts"
      "wofi"
      "zsh"
    ]
    ++ map (i: "hypr${i}") ["idle" "paper" "lock" "land"];
in
  utils.addSystemModules systemModules {
    imports = [
      ./hardware-configuration.nix
      inputs.disko.nixosModules.default
      inputs.home-manager.nixosModules.default
    ];

    home-manager = {
      extraSpecialArgs = {inherit inputs outputs host;};
      users = {
        "senyc" = utils.addUserModules userModules {
          home = rec {
            username = "senyc";
            homeDirectory = "/home/${username}";
            stateVersion = "23.11";
          };

          programs.home-manager.enable = true;
        };
      };
    };
    system.stateVersion = "23.11";
  }
