{
  pkgs,
  config,
  lib,
  ...
}: {
  options = {
    modules.user.hyprland.enable = lib.mkEnableOption "Enable hyprland";
  };
  config = let
    pointer = config.home.pointerCursor;
  in
    lib.mkIf config.modules.user.hyprland.enable {
      # Hyprland writes its own example hyprland.lua when none exists, replace it
      # rather than failing activation
      xdg.configFile."hypr/hyprland.lua".force = true;

      wayland.windowManager.hyprland = {
        enable = true;
        configType = "lua";
        settings = {
          config = {
            general = {
              gaps_in = 4;
              gaps_out = {
                top = 4;
                right = 8;
                bottom = 8;
                left = 8;
              };
              border_size = 1;
              layout = "dwindle";
              col.active_border = "0xff7f849c";
            };
            cursor = {
              inactive_timeout = 10;
            };
            input = {
              follow_mouse = 1;
              touchpad.natural_scroll = false;
              force_no_accel = true;
              sensitivity = 0.8; # -1.0 - 1.0, 0 means no modification.
              kb_options = "caps:escape";
            };
            ecosystem.no_update_news = true;
            misc = {
              focus_on_activate = true;
              enable_swallow = true;
              disable_hyprland_logo = true;
              disable_splash_rendering = true;
              vrr = 1;
            };
            decoration = {
              rounding = 5;
              shadow = {
                range = 30;
                render_power = 3;
              };
            };
            # Animations are disabled, so the previous custom bezier/animation
            # curves were dropped along with the (inert) settings that used them.
            animations.enabled = false;
            dwindle = {
              preserve_split = true; # you probably want this
              force_split = 2;
            };
            debug = {
              enable_stdout_logs = false;
              disable_logs = true;
            };
          };

          # Any monitor on any host: highest resolution, then its highest refresh rate
          monitor = {
            output = "";
            mode = "highres";
            position = "auto";
            scale = 1;
          };

          workspace_rule = {
            workspace = "1";
            default = true;
          };

          window_rule = [
            {
              match.class = "^(spotify)$";
              workspace = "4";
            }
            {
              match.class = "^(chromium-browser)$";
              workspace = "2";
              # Don't let Chromium steal focus when it requests activation
              # (e.g. Claude in Chrome driving a tab).
              suppress_event = "activate activatefocus";
            }
            {
              match.class = "^(obsidian)$";
              workspace = "6";
            }
            {
              match.class = "^(.blueman-manager-wrapped)$";
              float = true;
              size = ["monitor_w * 0.5" "monitor_h * 0.5"];
            }
            {
              match.title = "^(Qalculate!)$";
              size = ["monitor_w * 0.5" "monitor_h * 0.5"];
            }
            {
              match.class = "^(org.pulseaudio.pavucontrol)$";
              float = true;
              size = ["monitor_w * 0.5" "monitor_h * 0.5"];
            }
            # Claude Desktop's main window. Ruling only the tiled window (rather than
            # exec'ing the app onto 7) keeps the floating Quick Entry popup off workspace 7
            {
              match.class = "^(com\\.anthropic\\.Claude)$";
              match.float = false;
              workspace = "7 silent";
            }
            # Quick Entry: a transparent 606x470 frame around a small prompt bar, so drop
            # the decorations that outline the empty frame and dim behind it instead
            {
              match.class = "^(com\\.anthropic\\.Claude)$";
              match.float = true;
              center = true;
              border_size = 0;
              no_shadow = true;
              no_blur = true;
              rounding = 0;
              dim_around = true;
              animation = "popin 90%";
            }
          ];
        };

        extraLuaFiles."bindings" = ''
          local mod = "SUPER"
          local browser = "firefox"
          local altbrowser = "chromium --new-window"
          local terminal = "foot"

          hl.bind(mod .. " + Q", hl.dsp.exec_cmd(terminal))
          hl.bind(mod .. " + B", hl.dsp.exec_cmd(browser))

          hl.bind(mod .. " + X", hl.dsp.window.close())
          hl.bind(mod .. " + SHIFT + CONTROL + M", hl.dsp.exit())
          hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
          hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen())
          hl.bind(mod .. " + bracketleft", hl.dsp.group.prev())
          hl.bind(mod .. " + bracketright", hl.dsp.group.next())

          hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }))
          hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }))
          hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }))
          hl.bind(mod .. " + J", hl.dsp.focus({ direction = "down" }))

          hl.bind(mod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
          hl.bind(mod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
          hl.bind(mod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
          hl.bind(mod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))
          hl.bind(mod .. " + P", hl.dsp.window.pseudo())
          hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))

          hl.bind(mod .. " + SEMICOLON", hl.dsp.exec_cmd("pkill wofi || wofi --show=run"))
          hl.bind(mod .. " + s", hl.dsp.exec_cmd("search"))
          hl.bind(mod .. " + ALT + A", hl.dsp.exec_cmd("askclaude"))
          hl.bind(mod .. " + c", hl.dsp.exec_cmd("${pkgs.mako}/bin/makoctl dismiss --all"))

          -- Scroll through existing workspaces with mod + scroll
          hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
          hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

          -- Terminal
          hl.bind(mod .. " + E", hl.dsp.focus({ workspace = "1" }))
          hl.bind(mod .. " + SHIFT + E", hl.dsp.window.move({ workspace = "1" }))
          hl.bind(mod .. " + CONTROL + E", hl.dsp.window.move({ workspace = "1", follow = false }))

          -- cloned terminal
          hl.bind(mod .. " + I", hl.dsp.focus({ workspace = "1" }))
          hl.bind(mod .. " + SHIFT + I", hl.dsp.window.move({ workspace = "1" }))
          hl.bind(mod .. " + CONTROL + I", hl.dsp.window.move({ workspace = "1", follow = false }))

          -- Test
          --
          -- This should only contain chrome windows
          --
          -- This should be for things in active development
          -- Some examples include:
          -- 1. running application
          -- 2. test metrics
          --
          -- Basically if it isn't actively being worked on it should be removed from this workspace
          hl.bind(mod .. " + T", hl.dsp.focus({ workspace = "2" }))
          hl.bind(mod .. " + SHIFT + T", hl.dsp.window.move({ workspace = "2" }))
          hl.bind(mod .. " + CONTROL + T", hl.dsp.window.move({ workspace = "2", follow = false }))

          -- Browser
          -- These can be things that hang around and do not need to be actively worked on
          --
          -- Some examples include:
          -- 1. Documentation related to a feature
          -- 2. Random google search
          -- 3. Email
          -- 4. Virtual meeting, etc
          --
          -- Basically if it is on the web and does not include the three things mentioned in Test
          hl.bind(mod .. " + R", hl.dsp.focus({ workspace = "3" }))
          hl.bind(mod .. " + SHIFT + R", hl.dsp.window.move({ workspace = "3" }))
          hl.bind(mod .. " + CONTROL + R", hl.dsp.window.move({ workspace = "3", follow = false }))

          -- Music
          hl.bind(mod .. " + M", hl.dsp.focus({ workspace = "4" }))
          hl.bind(mod .. " + SHIFT + M", hl.dsp.window.move({ workspace = "4" }))
          hl.bind(mod .. " + CONTROL + M", hl.dsp.window.move({ workspace = "4", follow = false }))

          -- Other (messaging like discord)
          hl.bind(mod .. " + O", hl.dsp.focus({ workspace = "5" }))
          hl.bind(mod .. " + SHIFT + O", hl.dsp.window.move({ workspace = "5" }))
          hl.bind(mod .. " + CONTROL + O", hl.dsp.window.move({ workspace = "5", follow = false }))

          -- Notes (obsidian)
          hl.bind(mod .. " + N", hl.dsp.focus({ workspace = "6" }))
          hl.bind(mod .. " + SHIFT + N", hl.dsp.window.move({ workspace = "6" }))
          hl.bind(mod .. " + CONTROL + N", hl.dsp.window.move({ workspace = "6", follow = false }))

          -- Claude (desktop app)
          hl.bind(mod .. " + A", hl.dsp.focus({ workspace = "7" }))
          hl.bind(mod .. " + SHIFT + A", hl.dsp.window.move({ workspace = "7" }))
          hl.bind(mod .. " + CONTROL + A", hl.dsp.window.move({ workspace = "7", follow = false }))

          -- Ask Claude Desktop in a new chat (mod + space, or double-tap Alt)
          hl.bind(mod .. " + space", hl.dsp.exec_cmd("claudequick"))
          hl.bind("ALT + Alt_L", hl.dsp.exec_cmd("claudequick double"), { release = true })

          -- Screenshot
          hl.bind("Print", hl.dsp.exec_cmd("screenshot"))
          -- GIF recording (press once to start, again to stop)
          hl.bind("SHIFT + Print", hl.dsp.exec_cmd("gifrecord"))

          -- Voice dictation into the focused window (press once to start, again to type it)
          hl.bind(mod .. " + D", hl.dsp.exec_cmd("dictate"))

          -- These flags will allow for these to be used while the screen is locked
          hl.bind("XF86AudioMute", hl.dsp.exec_cmd("${pkgs.pamixer}/bin/pamixer -t"), { locked = true })
          hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("${pkgs.playerctl}/bin/playerctl play-pause"), { locked = true })
          hl.bind("XF86AudioNext", hl.dsp.exec_cmd("${pkgs.playerctl}/bin/playerctl next"), { locked = true })
          hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("${pkgs.playerctl}/bin/playerctl previous"), { locked = true })

          hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("${pkgs.brightnessctl}/bin/brightnessctl --class=backlight set +5%"), { locked = true, repeating = true })
          hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("${pkgs.brightnessctl}/bin/brightnessctl --class=backlight set 5%-"), { locked = true, repeating = true })

          hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("${pkgs.pamixer}/bin/pamixer -i 2"), { locked = true, repeating = true })
          hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("${pkgs.pamixer}/bin/pamixer -d 2"), { locked = true, repeating = true })

          hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
          hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

          hl.bind(mod .. " + CONTROL + L", hl.dsp.window.resize({ x = 20, y = 0, relative = true }), { repeating = true })
          hl.bind(mod .. " + CONTROL + H", hl.dsp.window.resize({ x = -20, y = 0, relative = true }), { repeating = true })
          hl.bind(mod .. " + CONTROL + K", hl.dsp.window.resize({ x = 0, y = -20, relative = true }), { repeating = true })
          hl.bind(mod .. " + CONTROL + J", hl.dsp.window.resize({ x = 0, y = 20, relative = true }), { repeating = true })

          hl.on("hyprland.start", function()
            hl.exec_cmd("waybar")
            hl.exec_cmd("spotify", { workspace = "4 silent" })
            hl.exec_cmd(altbrowser, { workspace = "2 silent" })
            hl.exec_cmd(browser, { workspace = "3 silent" })
            hl.exec_cmd("obsidian", { workspace = "6 silent" })
            hl.exec_cmd("claude-desktop")
            -- Attaches to tmux session
            hl.exec_cmd("sh -c 'export TMUX_TMPDIR=/run/user/1000; " .. terminal .. "'")

            hl.exec_cmd("${pkgs.hypridle}/bin/hypridle")
            hl.exec_cmd("hyprctl setcursor ${pointer.name} ${toString pointer.size}")
            -- Adds blueman to the bar
            hl.exec_cmd("blueman-applet")
          end)
        '';
      };
    };
}
