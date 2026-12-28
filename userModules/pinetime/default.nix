{
  config,
  lib,
  pkgs,
  ...
}:
with lib; {
  options = {
    modules.user.pinetime.enable = mkEnableOption "Enable PineTime companion and firmware tooling";
  };
  config = mkIf config.modules.user.pinetime.enable {
    home.packages = with pkgs; [
      # companions
      itd # daemon + itctl cli (time sync, notifications, music, DFU, filesystem)

      # firmware dev / flashing
      gcc-arm-embedded
      cmake
      openocd
      probe-rs-tools
    ];

    # itd forwards notifications/music and keeps the watch's clock synced while it runs.
    # Not started automatically; run `systemctl --user start itd` when you want the watch connected.
    systemd.user.services.itd = {
      Unit = {
        Description = "InfiniTime daemon";
        After = ["bluetooth.target"];
      };
      Service = {
        ExecStart = "${pkgs.itd}/bin/itd";
        Restart = "on-failure";
        RestartSec = 10;
      };
    };
  };
}
