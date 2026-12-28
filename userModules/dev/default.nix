{
  pkgs,
  config,
  lib,
  ...
}: {
  options = {
    modules.user.dev.enable = lib.mkEnableOption "Enable developer packages";
  };
  config = lib.mkIf config.modules.user.dev.enable {
    allowedUnfree = ["claude-code"];

    home.packages = with pkgs; [
      android-tools
      nmap
      claude-code
      fzf
      jq
      dig
      hyprpicker
      qpdf
      sqlite
      yq
    ];
  };
}
