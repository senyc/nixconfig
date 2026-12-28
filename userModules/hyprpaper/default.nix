{
  config,
  lib,
  ...
}: {
  options = {
    modules.user.hyprpaper.enable = lib.mkEnableOption "Enable hyprpaper";
  };

  config = let
    wallpaper = import ../../nix/wallpaper.nix;
  in
    lib.mkIf config.modules.user.hyprpaper.enable {
      services.hyprpaper = {
        enable = true;
        settings = {
          splash = false;
          preload = [
            "${wallpaper}"
          ];
          wallpaper = {
            monitor = "";
            path = "${wallpaper}";
          };
        };
      };
    };
}
