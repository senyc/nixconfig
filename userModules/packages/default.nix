{
  pkgs,
  lib,
  config,
  outputs,
  ...
}:
with lib; {
  options = {
    modules.user.packages.enable = mkEnableOption "Enable default home packages";
  };

  config = mkIf config.modules.user.packages.enable {
    # Allow certain unfree user-level packages
    allowedUnfree = [
      "spotify"
      "obsidian"
      "discord"
      "discord-unwrapped"
    ];

    nixpkgs.overlays = [outputs.overlays.addPackages];

    home.packages = with pkgs; [
      obsidian
      discord
      godot
      vlc
      yubikey-manager
      pavucontrol
      qalculate-qt
      senyc-nvimconfig
      claude-desktop
      spotify
    ];
  };
}
