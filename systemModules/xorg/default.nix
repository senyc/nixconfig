{
  lib,
  config,
  pkgs,
  ...
}: {
  options = {
    modules.system.xorg.enable = lib.mkEnableOption "Enables xorg-related settings";
  };
  config = lib.mkIf config.modules.system.xorg.enable {
    services.xserver.enable = true;
    services.displayManager.gdm.enable = true;
    services.desktopManager.gnome.enable = true;

    environment.systemPackages = with pkgs; [
      adwaita-icon-theme
      gnomeExtensions.appindicator
      xclip
    ];

    services.pulseaudio.enable = false;

    services.udev.packages = with pkgs; [gnome-settings-daemon];
  };
}
