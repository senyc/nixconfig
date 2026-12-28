{
  inputs,
  outputs,
  host,
  ...
}: let
  utils = import ../../nix/utils.nix {inherit inputs outputs;};
  systemModules = [
    "unfreePackages"
    "diskOld"
    "general"
    "greetd"
    "keyring"
    "network"
    "packages"
    "users"
    "containerization"
    "pipewire"
    "wayland"
    "tailscale"
    "nfs"
    # "steam"
    "pinetime"
  ];
  userModules =
    [
      "unfreePackages"
      "firefox"
      "chromium"
      "foot"
      "waybar"
      "cursor"
      "ssh"
      "direnv"
      "gh"
      "gtk"
      "dev"
      "git"
      "packages"
      "scripts"
      "wofi"
      "zsh"
      "starship"
      "tmux"
      "pinetime"
    ]
    ++ map (i: "hypr${i}") [
      "idle" "paper" "lock" "land"
    ];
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
            stateVersion = "25.05";
          };
          programs.home-manager.enable = true;
        };
      };
    };

    # Desktop is on ethernet; the idle wifi on the RTL8852CE fights its bluetooth for the radio
    boot.blacklistedKernelModules = ["rtw89_8852ce"];

    system.stateVersion = "23.11";
  }
