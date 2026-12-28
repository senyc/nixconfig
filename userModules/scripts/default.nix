{
  lib,
  config,
  pkgs,
  host,
  ...
}: let
  # claudequick's prompt. GTK3 hides placeholder text while the entry has focus (always,
  # here), so the label is drawn as the input's background; only the input is visible so
  # the empty result list underneath doesn't show.
  font = "JetBrainsMono Nerd Font, JetBrainsMono NF, monospace";
  claudePromptLabel = pkgs.writeText "claude-prompt-label.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" width="150" height="28" viewBox="0 0 150 28">
      <text x="0" y="20" font-family="${font}" font-size="21" fill="#d97757">✳</text>
      <text x="26" y="19.5" font-family="${font}" font-size="16" fill="#7f849c">Ask Claude</text>
      <text x="134" y="19.5" font-family="${font}" font-size="16" fill="#585b70">›</text>
    </svg>
  '';
  # Rasterized at build time: as an SVG, GTK re-renders the text (font lookup and all) on
  # every redraw of the input, which made typing stutter
  claudePromptLabelPng = scale:
    pkgs.runCommand "claude-prompt-label@${toString scale}x.png" {
      nativeBuildInputs = [pkgs.librsvg];
      FONTCONFIG_FILE = pkgs.makeFontsConf {
        fontDirectories = [pkgs.nerd-fonts.jetbrains-mono pkgs.dejavu_fonts];
      };
    } ''
      HOME=$TMPDIR rsvg-convert --zoom ${toString scale} ${claudePromptLabel} -o $out
    '';
  claudePromptStyle = pkgs.writeText "claude-prompt.css" ''
    * {
      font-family: "JetBrainsMono Nerd Font", "JetBrainsMono NF", monospace;
      font-size: 16px;
    }

    window, #outer-box, #inner-box, #scroll {
      margin: 0;
      padding: 0;
      border: none;
      background: transparent;
    }

    #input {
      margin: 0;
      min-height: 30px;
      padding: 12px 18px 12px 166px;
      border: 1px solid #7f849c;
      border-radius: 10px;
      background-color: #191919;
      background-image: -gtk-scaled(url("file://${claudePromptLabelPng 1}"), url("file://${claudePromptLabelPng 2}"));
      background-size: 150px 28px;
      background-repeat: no-repeat;
      background-position: 20px center;
      color: #cdd6f4;
      caret-color: #d97757;
      box-shadow: none;
      outline: none;
    }

    #input:focus {
      border-color: #d97757;
      box-shadow: none;
    }

    /* GTK's search magnifier would sit on top of the label */
    #input image {
      color: transparent;
      -gtk-icon-transform: scale(0);
    }
  '';
in
with lib; {
  options = {
    modules.user.scripts.enable = mkEnableOption "Enable helper scripts";
  };
  config = mkIf config.modules.user.scripts.enable {
    home.packages = with pkgs; [
      # Rebuilds this machine. The host is baked in at build time rather than read from
      # the hostname, so the laptop and desktop can't build each other's config
      (writeShellScriptBin "rebuild" ''
        FLAKE="''${NIXCONFIG:-$HOME/p/nixconfig}"
        ACTION="''${1:-switch}"
        [ $# -gt 0 ] && shift

        case "$ACTION" in
          switch|boot|test) SUDO=sudo ;;
          build|dry-build) SUDO= ;;
          *)
            echo "usage: rebuild [switch|boot|test|build|dry-build] [nixos-rebuild options]" >&2
            exit 1
            ;;
        esac

        if ! [ -f "$FLAKE/flake.nix" ]; then
          echo "No flake at $FLAKE, set NIXCONFIG to where nixconfig is cloned" >&2
          exit 1
        fi

        echo "$ACTION: ${host} ($FLAKE)"
        exec $SUDO nixos-rebuild "$ACTION" --flake "$FLAKE#${host}" "$@"
      '')

      (writeShellScriptBin "opengithub" ''

        cd $(tmux run "echo #{pane_start_path}")
        url=$(git remote get-url origin)

        if [[ $url == *github.com* ]]; then
            if [[ $url == git@* ]]; then
                url="''${url#git@}"
                url="''${url/:/\/}"
                url="https://$url"
            fi
            xdg-open "$url"
        else
            echo "This repository is not hosted on GitHub"
        fi
      '')

      (writeShellScriptBin "devflake" ''
        nix flake init --template github:senyc/flakes#dev
        echo 'use flake' > .envrc
        direnv allow
      '')

      (writeShellScriptBin "pythonflake" ''
        nix flake init --template github:senyc/flakes#python
        echo 'use flake' > .envrc
        direnv allow
      '')

      (writeShellScriptBin "screenshot" ''
        if ! [[ -d "$HOME/Pictures/screenshots/" ]]; then
            mkdir -p "$HOME/Pictures/screenshots/"
        fi
        date_string=$(date +"%Y-%m-%d_%H:%M:%S")
        ${grim}/bin/grim -g "$(${slurp}/bin/slurp -w 0 -b 80808044)" - | tee "$HOME/Pictures/screenshots/$date_string.png" | ${wl-clipboard}/bin/wl-copy
      '')

      (writeShellScriptBin "rmdockercontainers" ''
        for i in $(${docker}/bin/docker ps --all | awk '{print $1}' | tail -n +2); do
          ${docker}/bin/docker rm $i
        done
      '')

      (writeShellScriptBin "gifrecord" ''
        PID_FILE="/tmp/gifrecord.pid"
        INFO_FILE="/tmp/gifrecord.info"

        # Function to cleanup stale files
        cleanup_stale() {
            rm -f "$PID_FILE" "$INFO_FILE"
        }

        # Check if already recording
        if [ -f "$PID_FILE" ]; then
            pid=$(cat "$PID_FILE")

            # Check if process is still running
            if kill -0 "$pid" 2>/dev/null; then
                # Stop the recording
                kill -INT "$pid"

                # Give it a moment to finish writing
                sleep 1

                # Read saved info
                temp_video=$(sed -n '1p' "$INFO_FILE")
                temp_palette=$(sed -n '2p' "$INFO_FILE")
                output_gif=$(sed -n '3p' "$INFO_FILE")

                ${libnotify}/bin/notify-send "GIF Recorder" "Processing..."

                # Convert to GIF
                ${ffmpeg}/bin/ffmpeg -y -i "$temp_video" -vf "fps=15,scale=iw:-1:flags=lanczos,palettegen" "$temp_palette" 2>/dev/null
                ${ffmpeg}/bin/ffmpeg -i "$temp_video" -i "$temp_palette" -filter_complex "fps=15,scale=iw:-1:flags=lanczos[x];[x][1:v]paletteuse" -y "$output_gif" 2>/dev/null

                # Cleanup
                rm -f "$temp_video" "$temp_palette" "$PID_FILE" "$INFO_FILE"

                ${libnotify}/bin/notify-send "GIF Recorder" "GIF saved as $output_gif"
                exit 0
            else
                # Stale PID file
                cleanup_stale
            fi
        fi

        # Start new recording
        temp_video="/tmp/video_$(date +%s)_$RANDOM.mp4"
        output_gif="$HOME/Downloads/output_$(date +%Y%m%d_%H%M%S).gif"
        temp_palette=$(mktemp --suffix=.png)

        # Save info for later
        cat > "$INFO_FILE" << EOF
        $temp_video
        $temp_palette
        $output_gif
        EOF

        # Select area
        region=$(${slurp}/bin/slurp -w 0 -b 80808044)
        if [ -z "$region" ]; then
            ${libnotify}/bin/notify-send "GIF Recorder" "No region selected"
            cleanup_stale
            exit 1
        fi

        ${libnotify}/bin/notify-send "GIF Recorder" "Recording started. Run again to stop."

        # Start recording in background
        ${wf-recorder}/bin/wf-recorder -g "$region" -f "$temp_video" &
        echo $! > "$PID_FILE"
      '')

      # Local speech-to-text: run once to start recording, again to transcribe with
      # whisper.cpp and type the text into the focused window (works through ssh,
      # since the remote side only sees keystrokes). Nothing is sent; Enter is yours.
      (writeShellScriptBin "dictate" ''
        STATE="''${XDG_RUNTIME_DIR:-/tmp}/dictate"
        PID_FILE="$STATE.pid"
        WAV="$STATE.wav"
        MODEL_DIR="$HOME/.local/share/whisper"
        MODEL="$MODEL_DIR/ggml-small.en.bin"

        notify() { ${libnotify}/bin/notify-send -t "''${2:-2000}" "Dictate" "$1"; }

        if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
            pid=$(cat "$PID_FILE")
            kill -INT "$pid"
            # Wait for pw-record to finish writing the wav header
            while kill -0 "$pid" 2>/dev/null; do sleep 0.05; done
            rm -f "$PID_FILE"

            # Whisper hallucinates words ("you", "Thank you.") from silence, so skip
            # recordings that never get louder than background noise
            peak=$(${ffmpeg}/bin/ffmpeg -hide_banner -i "$WAV" -af volumedetect -f null - 2>&1 \
                | sed -nE 's/.*max_volume: (-?[0-9]+).*/\1/p')
            if [ -z "$peak" ] || [ "$peak" -lt -45 ]; then
                rm -f "$WAV"
                notify "No speech detected"
                exit 0
            fi

            notify "Transcribing..." 1000
            # Drop whisper's non-speech markers like [BLANK_AUDIO] or (wind blowing)
            text=$(${whisper-cpp}/bin/whisper-cli -m "$MODEL" -f "$WAV" -nt -np -sns -t 8 2>/dev/null \
                | sed -E 's/\[[^]]*\]|\([^)]*\)//g' | tr '\n' ' ' | sed -E 's/ +/ /g; s/^ //; s/ $//')
            rm -f "$WAV"

            if [ -z "$text" ]; then
                notify "No speech detected"
                exit 0
            fi
            ${wtype}/bin/wtype -- "$text"
            exit 0
        fi
        rm -f "$PID_FILE"

        if ! [ -f "$MODEL" ]; then
            notify "Downloading whisper model (one time)..." 5000
            mkdir -p "$MODEL_DIR"
            (cd "$MODEL_DIR" && ${whisper-cpp}/bin/whisper-cpp-download-ggml-model small.en) || {
                notify "Model download failed"
                exit 1
            }
        fi

        ${pipewire}/bin/pw-record --rate 16000 --channels 1 "$WAV" &
        echo $! > "$PID_FILE"
        notify "Listening... run again to stop"
      '')

      # RDP into the server's desktop over tailscale; extra args go straight to xfreerdp
      (writeShellScriptBin "remoteserver" ''
        exec ${freerdp}/bin/xfreerdp /v:server /u:senyc /d: /dynamic-resolution +clipboard /cert:tofu "$@"
      '')

      (writeShellScriptBin "ghid" ''
        print_help() {
          echo "usage: ghid issue [prefix]"
          echo
          echo "Creates and attaches a branch to the issue."
          echo "Checks out the created branch, if specified, will"
          echo "prepend the prefix in the form of <prefix>-<issue #>"
          echo "If not specified will default to the format of"
          echo "issue_<issue #>"
          echo
          echo "options"
          echo "  -h --help          Displays this help and exits"
        }

        if [[ "$1" =~ ^(-h|--help)$ ]]; then
          print_help
          exit 0
        fi

        if [[ -z $1 ]]; then
          print_help
          exit 1
        fi

        if [[ -n $2 ]]; then
          gh issue develop "$1" -c -n "$2-$1"
        else
          gh issue develop "$1" -c -n "issue_$1"
        fi
      '')

      # Simple reminder for available conventional commits (as based on angular commit convention)
      (writeShellScriptBin "commits" ''
        echo "-------------------Conventional commits------------------"
        echo "build: Changes that affect the build system"
        echo "ci: Changes to our CI configuration files and scripts"
        echo "docs: Documentation only changes"
        echo "feat: A new feature"
        echo "fix: A bug fix"
        echo "perf: A code change that improves performance"
        echo "refactor: A code change that neither fixes a bug nor adds a feature"
        echo "style: Changes that do not affect the function at all (white space, etc.)"
        echo "test: Adding missing tests or correcting existing tests"
        echo "revert: first include title of commit in the body include sha"
        echo "chore: grunt tasks; no production code change, e.g. update .gitignore, nothing main user would see"
        echo "---------------------------------------------------------"
      '')

      (writeShellScriptBin "askclaude" ''
        INPUT=$(printf "" | wofi --dmenu --prompt "Ask Claude:")

        if [ -z "$INPUT" ]; then
            exit 0
        fi

        encoded=$(printf '%s' "$INPUT" | ${jq}/bin/jq -sRr @uri)
        firefox "https://claude.ai/new?q=$encoded" &
      '')

      # Asks Claude Desktop from any workspace. Claude's own Quick Entry only opens while its
      # main window has focus, so prompt with wofi instead; Enter opens a new chat in the
      # desktop app (Ctrl+N), pastes the prompt and sends it, landing you on that chat.
      # Escape just closes the prompt.
      (writeShellScriptBin "claudequick" ''
        # "double" only fires on the second call within 350ms (double-tap Alt)
        if [ "$1" = "double" ]; then
            STAMP="''${XDG_RUNTIME_DIR:-/tmp}/claudequick"
            NOW=$(date +%s%3N)
            LAST=$(cat "$STAMP" 2>/dev/null || echo 0)
            if [ $((NOW - LAST)) -ge 350 ]; then
                echo "$NOW" >"$STAMP"
                exit 0
            fi
            rm -f "$STAMP"
        fi

        # Pressing it again while the prompt is open closes it
        pkill wofi && exit 0

        TEXT=$(wofi --dmenu --prompt "Ask Claude" --width 900 --height 58 --style ${claudePromptStyle} </dev/null)
        [ -z "$TEXT" ] && exit 0

        MAIN=$(hyprctl clients -j | ${jq}/bin/jq -r '[.[] | select(.class == "com.anthropic.Claude" and (.floating | not))][0].address // empty')
        [ -z "$MAIN" ] && exit 0

        dsp() { hyprctl dispatch "$1" >/dev/null; }
        key() { dsp "hl.dsp.send_shortcut({ mods = \"$1\", key = \"$2\", window = \"address:$MAIN\" })"; }

        # Paste rather than type, keeping a text clipboard to put back afterwards
        OLD=""
        if ${wl-clipboard}/bin/wl-paste -l 2>/dev/null | grep -qx 'text/plain.*'; then
            OLD=$(${wl-clipboard}/bin/wl-paste -n)
        fi
        printf '%s' "$TEXT" | ${wl-clipboard}/bin/wl-copy

        dsp "hl.dsp.focus({ window = \"address:$MAIN\" })"
        key CTRL n
        sleep 0.3
        key CTRL v
        sleep 0.1
        key "" Return

        if [ -n "$OLD" ]; then
            sleep 0.3
            printf '%s' "$OLD" | ${wl-clipboard}/bin/wl-copy
        fi
      '')

      (writeShellScriptBin "search" ''
        CACHE_DIR="''${XDG_RUNTIME_DIR:-$HOME/.cache}/"
        CACHE_FILE="$CACHE_DIR/search"
        BOOKMARKS_FILE="$HOME/.bookmarks"

        # If cache file does not exist, create it
        if  [[ ! -e "$CACHE_FILE" ]]; then
          touch $CACHE_FILE
        fi

        is_url() {
          local input="$1"

          if [[ "$input" =~ ^(https?://)?[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}(/.*)?$ ]]; then
            return 0  # true
          else
            return 1  # false
          fi
        }

        # Configuration
        BROWSER="firefox"
        SEARCH_ENGINE="https://google.com/search?q="

        # Build the list of options
        declare -A bookmark_map
        options=""

        # Read bookmarks if file exists
        if [[ -f "$BOOKMARKS_FILE" ]]; then
          while IFS= read -r line; do
            # Skip empty lines and comments
            [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue

            # Parse "name => url" format
            if [[ "$line" =~ ^(.+)[[:space:]]*=\>[[:space:]]*(.+)$ ]]; then
              name="''${BASH_REMATCH[1]}"
              url="''${BASH_REMATCH[2]}"
              # Trim whitespace
              name="$(echo "$name" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
              url="$(echo "$url" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
              bookmark_map["$name"]="$url"
              if [[ -n "$options" ]]; then
                options="$options"$'\n'
              fi
              options="$options$name"
            fi
          done < "$BOOKMARKS_FILE"
        fi

        # Add cached searches
        if [[ -f "$CACHE_FILE" && -s "$CACHE_FILE" ]]; then
          if [[ -n "$options" ]]; then
            options="$options"$'\n'
          fi
          options="$options$(tac "$CACHE_FILE")"
        fi

        # Run wofi to select
        INPUT=$(printf "%s" "$options" | wofi --dmenu --prompt "Search:" --no-sort)

        # Exit if wofi is canceled
        if [ -z "$INPUT" ]; then
            exit 0
        fi

        # Check if it's a bookmark
        if [[ -n "''${bookmark_map[$INPUT]}" ]]; then
          "$BROWSER" "''${bookmark_map[$INPUT]}" &
        else
          # Add to cache if not already there
          if ! grep -Fxq "$INPUT" "$CACHE_FILE" 2>/dev/null; then
            echo "$INPUT" >> "$CACHE_FILE"
          fi

          # Handle as URL or search query
          if is_url "$INPUT"; then
            "$BROWSER" "$INPUT" &
          else
            "$BROWSER" "''${SEARCH_ENGINE}''${INPUT}" &
          fi
        fi
      '')
    ];
  };
}
