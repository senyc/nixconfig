{
  config,
  lib,
  ...
}: {
  options = {
    modules.user.ssh.enable = lib.mkEnableOption "Enable ssh configuration";
  };
  config = lib.mkIf config.modules.user.ssh.enable {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = {
        "github.com" = {
          Hostname = "github.com";
          User = "git";
          IdentityFile = [
            "~/.ssh/id_ecdsa_sk"
            "~/.ssh/id_ed25519_sk"
            # "~/.ssh/id_personal"
          ];
        };
        "*" = {
          SetEnv.TERM = "xterm-256color";
          # Previous home-manager defaults, kept to preserve behavior
          ForwardAgent = false;
          AddKeysToAgent = "no";
          Compression = false;
          ServerAliveInterval = 0;
          ServerAliveCountMax = 3;
          HashKnownHosts = false;
          UserKnownHostsFile = "~/.ssh/known_hosts";
          ControlMaster = "no";
          ControlPath = "~/.ssh/master-%r@%n:%p";
          ControlPersist = "no";
        };
      };
      extraConfig = ''
        Include ~/.ssh/extra_config
      '';
    };
  };
}
