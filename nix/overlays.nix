{
  inputs,
  outputs,
}: {
  addPackages = final: prev: {
    senyc-nvimconfig = inputs.neovim-config.packages.x86_64-linux.default;
    # FHS variant so MCP servers launched via npx/uvx work. Hyprland isn't a
    # desktop Chromium recognizes, so force libsecret (gnome-keyring) over plaintext.
    # Runs under XWayland: Quick Entry's global shortcut is an X key grab there,
    # while the Wayland portal path fails on xdg-desktop-portal >= 1.20.
    # GTK's file chooser aborts without its GSettings schemas, so expose them.
    # Links go through xdg-open, but the app narrows PATH at startup to system
    # dirs (/usr/bin, /run/current-system/sw/bin, ...), so the home-manager
    # Firefox isn't found and clicks silently do nothing. Ship an xdg-open in
    # the FHS /usr/bin (first on that PATH) that restores the PATH the app
    # started with, and drop the X11 backend Electron passes down so Firefox
    # runs on Wayland and hands the URL to the already-running instance
    claude-desktop = let
      upstream = inputs.claude-desktop.packages.x86_64-linux;
      xdgOpen = final.writeShellScriptBin "xdg-open" ''
        if [ -n "''${CLAUDE_DESKTOP_STARTED_PATH:-}" ]; then
          export PATH="$CLAUDE_DESKTOP_STARTED_PATH"
        fi
        exec env -u GDK_BACKEND ${final.xdg-utils}/bin/xdg-open "$@"
      '';
      fhs = upstream.claude-desktop-fhs.override {
        claude-desktop = prev.symlinkJoin {
          name = "claude-desktop";
          paths = [upstream.claude-desktop xdgOpen];
          meta = {inherit (upstream.claude-desktop.meta) description;};
        };
      };
    in
      prev.symlinkJoin {
        name = "claude-desktop";
        paths = [fhs];
        nativeBuildInputs = [final.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/claude-desktop \
            --set-default CLAUDE_PASSWORD_STORE gnome-libsecret \
            --add-flags --ozone-platform=x11 \
            --prefix XDG_DATA_DIRS : ${final.gtk3}/share/gsettings-schemas/${final.gtk3.name} \
            --prefix XDG_DATA_DIRS : ${final.gsettings-desktop-schemas}/share/gsettings-schemas/${final.gsettings-desktop-schemas.name}
        '';
      };
  };
}
