{
  config,
  lib,
  pkgs,
  ...
}:
with lib; {
  options = {
    modules.system.pinetime.enable = mkEnableOption "Enable PineTime support (bluetooth, SWD probe access)";
  };
  config = mkIf config.modules.system.pinetime.enable {
    # The watch talks BLE; itd goes through bluez over dbus
    hardware.bluetooth.enable = true;

    # udev rules for SWD debug probes (ST-Link, CMSIS-DAP, J-Link, ...) used to flash the bootloader/firmware
    services.udev.packages = with pkgs; [openocd probe-rs-tools];
    users.groups.plugdev = {};
    users.users.senyc.extraGroups = ["plugdev" "dialout"];
  };
}
