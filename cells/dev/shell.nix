{ inputs, ... }:
{
  config.systems = [ "x86_64-linux" ];

  config.perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = [
          inputs.self.overlays.default
        ];
      };

      formatter = pkgs.nixfmt;

      checks = {
        actionlint = pkgs.runCommand "actionlint-check" { nativeBuildInputs = [ pkgs.actionlint ]; } ''
          cd ${inputs.self}
          actionlint .github/workflows/*.yml
          touch "$out"
        '';

        deadnix = pkgs.runCommand "deadnix-check" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
          cd ${inputs.self}
          deadnix --fail cells flake.nix
          touch "$out"
        '';

        statix = pkgs.runCommand "statix-check" { nativeBuildInputs = [ pkgs.statix ]; } ''
          cd ${inputs.self}
          statix check cells
          touch "$out"
        '';

        nixfmt =
          pkgs.runCommand "nixfmt-check"
            {
              nativeBuildInputs = [
                pkgs.findutils
                pkgs.nixfmt
              ];
            }
            ''
              cd ${inputs.self}
              nixfmt --check flake.nix $(find cells secrets -type f -name '*.nix')
              touch "$out"
            '';

        pre-commit-check = inputs.git-hooks-nix.lib.${system}.run {
          src = ../../.;
          hooks = {
            nixfmt.enable = true;
            statix.enable = true;
            deadnix.enable = true;
            actionlint.enable = true;
            end-of-file-fixer.enable = true;
            trim-trailing-whitespace.enable = true;
            mail-tools = {
              enable = true;
              name = "Mail tool behavior and type checks";
              entry = "${pkgs.mail-tools.check}/bin/check-mail-tools";
              # Git hooks run from the checkout; don't depend on space in /tmp.
              args = [ "." ];
              files = "^(pkgs/mail-tools/|cells/programs/mail\\.nix|cells/dev/(mail-checks|shell)\\.nix)";
              pass_filenames = false;
            };
          };
        };
      };

      devShells.default = pkgs.mkShellNoCC {
        shellHook = ''
          ${config.checks.pre-commit-check.shellHook}

                echo "
           ______   _           _
          |  ____| | |         | |
          | |__    | |   __ _  | | __   ___   ___
          |  __|   | |  / _\` | | |/ /  / _ \ / __|
          | |      | | | (_| | |   <  |  __/ \\__ \\
          |_|      |_|  \__,_| |_|\_\  \___| |___/
                "
        '';
        nativeBuildInputs =
          with pkgs;
          [
            git
            neovim
            # Real OAuth-adapter routing smoke test (synthetic credentials).
            bun
            opencode

            actionlint
            attic-client
            deadnix
            nh
            nil
            nix-diff
            nix-fast-build
            nix-output-monitor
            nix-tree
            nix-update
            nixd
            nixfmt
            nixos-generators
            nurl
            nvd
            shellcheck
            # Offline mail-tool tests and type checking, also run by pre-commit.
            python3
            ty
            mail-tools
            neomutt
            notmuch
            shfmt
            statix
            vscode-json-languageserver

            commitlint
            editorconfig-checker
            just
          ]
          ++ (config.checks.pre-commit-check.enabledPackages or [ ]);
      };
    };
}
