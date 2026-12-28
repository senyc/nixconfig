{
  lib,
  config,
  ...
}:
with lib; {
  options = {
    modules.user.unfreePackages.enable = mkEnableOption "Enable unfree home packages";
    allowedUnfree = mkOption {
      type = types.listOf types.str;
      default = [];
    };
  };
  # The prefix match covers unfree sources that are checked separately from their
  # package, such as upwork's "upwork_<version>_amd64.deb"
  config.nixpkgs.config.allowUnfreePredicate = p: let
    name = getName p;
  in
    any (allowed: name == allowed || hasPrefix "${allowed}_" name) config.allowedUnfree;
}
