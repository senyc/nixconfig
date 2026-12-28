{
  pkgs,
  config,
  lib,
  ...
}:
with lib; {
  options = {
    modules.system.packages.enable = mkEnableOption "Enable root packages";
  };
  config = mkIf config.modules.system.packages.enable {
    services.postgresql.enable = true;
    programs.nix-ld.enable = true;
    programs.nix-ld.libraries = [pkgs.alsa-lib]; # libasound.so.2, needed by Claude Code voice calls

    environment.systemPackages = with pkgs; [
      curl
      fd
      lsof
      gcc
      gnumake
      go
      ffmpeg
      sox # provides `rec`, used by Claude Code voice mode for mic capture
      lm_sensors # run sudo sensors-detect initially then sensors to get results
      nodejs
      # Without its offline HTML manual, which fails to build in nixpkgs (sphinx can't
      # find search_scorer.js) and which NixOS otherwise installs. Drop once fixed.
      (builtins.removeAttrs python3 ["doc"])
      ripgrep
      tree
      unzip
      wget
      which
      zip
    ];

    programs.zsh.enable = true;
  };
}
