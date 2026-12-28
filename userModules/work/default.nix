{
  config,
  lib,
  pkgs,
  outputs,
  ...
}: {
  options = {
    modules.user.work.enable = lib.mkEnableOption "Enable work configurations";
  };
  config = lib.mkIf config.modules.user.work.enable {
    # Enable work unfree packages
    nixpkgs.overlays = [outputs.overlays.addPackages];
    allowedUnfree = ["slack" "upwork" "zoom" "vscode"];
    home.packages = with pkgs; [
      goose
      kubectl
      slack
      stern
      zoom-us
      vscode
      peek
      sqlcmd
      flameshot
      upwork
    ];
    programs.tmux.tmuxinator.enable = true;
    programs.zsh.shellAliases.k = "kubectl";
  };
}
