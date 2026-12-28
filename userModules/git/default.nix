{
  config,
  lib,
  pkgs,
  ...
}: {
  options = {
    modules.user.git.enable = lib.mkEnableOption "Enable git";
  };
  config = lib.mkIf config.modules.user.git.enable {
    programs.git = {
      enable = true;
      ignores = ["local.env"];
      settings = {
        user = {
          name = "senyc";
          email = "95313103+senyc@users.noreply.github.com";
        };
        core = {
          pager = "less";
        };
        pull = {
          rebase = true;
        };
        init = {
          defaultBranch = "main";
        };
        url = {
          "git@github.com:" = {
            insteadOf = "gh:";
          };
          "git@github.com-work:" = {
            insteadOf = "gw:";
          };
        };
      };
      hooks = {
        pre-push = pkgs.writeTextFile {
          name = "pre-push";
          executable = true;
          text = /* bash */ ''
              # Check if package.json exists to determine if it's an npm project
              # TODO: update this to not matter what the pwd is
              if [ -f package.json ]; then
                echo "Found package.json. Running TypeScript compiler..."
                # Run TypeScript compiler
                npx tsc --noEmit
                # Run eslint
                # npx eslint .

                # Check if tsc was successful
                if [ $? -ne 0 ]; then echo "TypeScript compilation failed. Push aborted."
                  exit 1
                fi

              else
                echo "No package.json found. Skipping TypeScript compilation."
              fi
            '';
        };
        commit-msg = pkgs.writeTextFile {
          name = "commit-msg";
          executable = true;
          text = /* bash */
            ''
              title=$(head -1 "$1")

              # Checking that commit follows commit guidelines
              #   based on: https://www.conventionalcommits.org/en/v1.0.0/
              if ! (echo "$title" | grep -qE "^Merge"); then
                  if ! (echo "$title" | grep -qE "^(.+)(\(.+?\))?!?: .{1,}$"); then
                      echo "Aborting commit. Your commit message is invalid. Please follow the conventional commit guidelines" >&2
                      exit 1
                  fi
              fi
            '';
        };
      };
    };
  };
}
