{
  inputs,
  outputs,
  host,
  lib,
  ...
}: let
  utils = import ../../nix/utils.nix {inherit inputs outputs;};
  systemModules = [
    "unfreePackages"
    "disk"
    "general"
    "greetd"
    "keyring"
    "network"
    "packages"
    "users"
    "containerization"
    # "steam"
    "wayland"
    "pipewire"
    "tailscale"
    "nfs"
  ];
  userModules =
    [
      "unfreePackages"
      "firefox"
      "chromium"
      "cursor"
      "ssh"
      "direnv"
      "waybar"
      "gh"
      "gtk"
      "dev"
      "git"
      "foot"
      "packages"
      "scripts"
      "wofi"
      "zsh"
      "starship"
      "tmux"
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
            stateVersion = "25.05";
          };

          programs.home-manager.enable = true;
        };
      };
    };

    # nixos-rebuild picks the host by hostname. "nixos" is the desktop, whose
    # unencrypted disk layout can't boot this machine
    networking.hostName = lib.mkForce host;

    system.stateVersion = "23.11";
  }
