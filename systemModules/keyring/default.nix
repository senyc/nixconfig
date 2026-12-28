{
  config,
  lib,
  pkgs,
  ...
}:
with lib; {
  options = {
    modules.system.keyring.enable = mkEnableOption "Enable gnome-keyring as the Secret Service provider";
  };
  config = mkIf config.modules.system.keyring.enable {
    # Provides org.freedesktop.secrets for libsecret apps (Electron safeStorage, e.g. Claude Desktop)
    services.gnome.gnome-keyring.enable = true;
    # Unlock the login keyring with the password typed into tuigreet
    security.pam.services.greetd.enableGnomeKeyring = true;
    environment.systemPackages = [pkgs.seahorse];
  };
}
