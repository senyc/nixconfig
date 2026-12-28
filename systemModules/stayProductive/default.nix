{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.modules.system.stayProductive;

  # Runs as root so it can see every user's processes, Hyprland sockets and browser profiles
  stayproductive = pkgs.writers.writePython3Bin "stayproductive" {
    libraries = [pkgs.python3Packages.lz4];
    flakeIgnore = ["E501"];
  } ''
    import glob
    import json
    import os
    import re
    import signal
    import socket
    import urllib.parse

    import lz4.block

    PATTERN = re.compile("|".join(json.loads(os.environ["STAYPRODUCTIVE_PATTERNS"])), re.IGNORECASE)
    STEAM_NAMES = {"steam", "steamwebhelper", "steam-runtime-l", "reaper", "pressure-vessel"}
    STEAM_ENV = (b"SteamAppId=", b"SteamGameId=", b"STEAM_COMPAT_APP_ID=")
    STEAM_PATHS = ("/.local/share/Steam/", "/steamapps/")
    BROWSERS = ("firefox", "chromium", "chrome", "brave", "librewolf", "vivaldi", "zen")


    def read(path):
        try:
            with open(path, "rb") as f:
                return f.read()
        except OSError:
            return b""


    def procs():
        for pid in filter(str.isdigit, os.listdir("/proc")):
            pid = int(pid)
            if pid == os.getpid():
                continue
            yield pid


    def comm(pid):
        return read(f"/proc/{pid}/comm").decode(errors="replace").strip()


    def cmdline(pid):
        return read(f"/proc/{pid}/cmdline").replace(b"\0", b" ").decode(errors="replace")


    def kill(pid, reason):
        try:
            os.kill(pid, signal.SIGKILL)
            print(f"killed {pid} ({comm(pid) or '?'}): {reason}")
        except ProcessLookupError:
            pass


    def is_steam(pid):
        if comm(pid) in STEAM_NAMES:
            return "steam process"
        if any(p in cmdline(pid) for p in STEAM_PATHS):
            return "steam path in cmdline"
        env = read(f"/proc/{pid}/environ")
        if any(e in env for e in STEAM_ENV):
            return "steam game"
        return None


    def matches(*texts):
        text = " ".join(urllib.parse.unquote_plus(t or "") for t in texts)
        return PATTERN.search(text) is not None


    def is_browser(pid):
        name = comm(pid).lower()
        return any(b in name for b in BROWSERS)


    def kill_browsers(uid, reason, family=None):
        for pid in procs():
            try:
                if os.stat(f"/proc/{pid}").st_uid != uid:
                    continue
            except OSError:
                continue
            if is_browser(pid) and (family is None or family in comm(pid).lower()):
                kill(pid, reason)


    def hyprland_windows():
        # Active tab title of every browser window, via each running Hyprland instance's IPC socket
        for sock in glob.glob("/run/user/*/hypr/*/.socket.sock"):
            try:
                s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                s.settimeout(2)
                s.connect(sock)
                s.sendall(b"j/clients")
                data = b""
                while chunk := s.recv(65536):
                    data += chunk
                s.close()
                yield from json.loads(data)
            except (OSError, ValueError):
                continue


    def firefox_tabs(home):
        # Every open tab (not just the visible one) from Firefox's live session file
        for path in glob.glob(f"{home}/.mozilla/firefox/*/sessionstore-backups/recovery.jsonlz4"):
            data = read(path)
            if not data.startswith(b"mozLz40\0"):
                continue
            try:
                session = json.loads(lz4.block.decompress(data[8:]))
            except (ValueError, lz4.block.LZ4BlockError):
                continue
            for window in session.get("windows", []):
                for tab in window.get("tabs", []):
                    entries = tab.get("entries", [])
                    if entries:
                        entry = entries[min(tab.get("index", len(entries)), len(entries)) - 1]
                        yield entry.get("url"), entry.get("title")


    for pid in procs():
        reason = is_steam(pid)
        if reason:
            kill(pid, reason)

    for window in hyprland_windows():
        title = window.get("title", "")
        if matches(title) and is_browser(window.get("pid", 0)):
            kill(window["pid"], f"window title {title!r}")

    for home in glob.glob("/home/*"):
        try:
            uid = os.stat(home).st_uid
        except OSError:
            continue
        for url, title in firefox_tabs(home):
            if matches(url, title):
                kill_browsers(uid, f"firefox tab {url!r}", family="firefox")
                break
  '';
in {
  options = {
    modules.system.stayProductive = {
      enable = mkEnableOption "Kill steam, steam games and browsers with piracy streaming sites open, every minute";
      patterns = mkOption {
        type = types.listOf types.str;
        description = "Case-insensitive regexes matched against browser tab URLs and titles (including search queries)";
        default = [
          "soap\\W*2\\W*day"
          "123\\W*movies"
          "putlocker"
          "fmovies"
          "f2movies"
          "gomovies"
          "solarmovie"
          "primewire"
          "yesmovies"
          "hdtoday"
          "lookmovie"
          "myflixer"
          "sflix"
          "flixtor"
          "theflixer"
          "himovies"
          "bflix"
          "watchseries"
          "movies\\W*joy"
          "hurawatch"
          "gogoanime"
          "9anime"
          "aniwave"
          "hianime"
          "kissanime"
          "kisscartoon"
          "free\\W*movies?\\W*online"
          "watch\\W*free\\W*movies"
          "streaming\\W*free"
        ];
      };
    };
  };
  config = mkIf cfg.enable {
    systemd.services.stayproductive = {
      description = "Kill steam and piracy streaming browser tabs";
      environment.STAYPRODUCTIVE_PATTERNS = builtins.toJSON cfg.patterns;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${stayproductive}/bin/stayproductive";
      };
    };

    systemd.timers.stayproductive = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "minutely";
        AccuracySec = "1s";
        Persistent = true;
      };
    };
  };
}
