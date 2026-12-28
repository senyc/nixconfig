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
