{
  config,
  lib,
  ...
}: {
  options = {
    modules.user.firefox.enable = lib.mkEnableOption "Enable firefox";
  };
  config = lib.mkIf config.modules.user.firefox.enable {
    programs.firefox = {
      enable = true;
      configPath = ".mozilla/firefox";
      # Installed and updated from addons.mozilla.org, can still be disabled in about:addons
      policies.ExtensionSettings = let
        addon = slug: {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
          installation_mode = "normal_installed";
        };
      in {
        "{446900e4-71c2-419f-a6a7-df9c091e268b}" = addon "bitwarden-password-manager";
        "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = addon "vimium-ff";
      };
      profiles = {
        default = {
          settings = {
            # Simplifies new tab page
            "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
            "browser.newtabpage.activity-stream.feeds.topsites" = false;
            "browser.newtabpage.activity-stream.showSponsored" = false;
            "browser.newtabpage.activity-stream.showWeather" = false;

            "browser.aboutwelcome.didSeeFinalScreen" = true;
            "app.normandy.first_run" = false;
            "trailhead.firstrun.didSeeAboutWelcome" = true;

            # WebGPU is still off by default on Linux
            "dom.webgpu.enabled" = true;
          };
        };
      };
    };
  };
}
