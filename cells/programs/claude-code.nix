{ inputs, ... }:
{
  config.my.branches.desktop.hmModules = [
    (
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        claude = inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.default;
        # Declared by shell/claude-gh-token.nix only when the secret exists.
        ghTokenPath = config.sops.secrets.github_token_claude.path or null;
        # Read at launch, so every entry point (terminal, IDE, URL handler)
        # gets the scoped token and the value never enters the Nix store.
        ghTokenArgs = lib.optionalString (ghTokenPath != null) ''
          --run 'f=${ghTokenPath}; if [ -r "$f" ]; then export GH_TOKEN="$(< "$f")"; fi'
        '';
        wrappedClaude = pkgs.symlinkJoin {
          name = "claude-code-with-context-mode";
          paths = [ claude ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          # Make strict sandbox mode work even when launched outside a dev shell.
          postBuild = ''
            wrapProgram "$out/bin/claude" \
              --prefix CLAUDE_CODE_PLUGIN_DIRS : "${pkgs.context-mode-agent}" \
              --prefix PATH : "${
                lib.makeBinPath [
                  pkgs.bubblewrap
                  pkgs.socat
                ]
              }" \
              ${ghTokenArgs}
          '';
        };
      in
      {
        # Load the store plugin only through this launcher, not via mutable settings.
        home.packages = [ wrappedClaude ];

        # Global Claude Code conventions, applied across every project unless
        # a repository's own CLAUDE.md overrides them.
        home.file.".claude/CLAUDE.md" = {
          source = ./claude/CLAUDE.md;
          force = true;
        };

        # PreToolUse hook referenced from the mutable ~/.claude/settings.json.
        # Asks for sandbox escapes, SSH and recursive rm; otherwise defers.
        home.file.".claude/hooks/command-guard" = {
          source = lib.getExe (
            pkgs.writeShellApplication {
              name = "command-guard";
              runtimeInputs = [ pkgs.jq ];
              text = builtins.readFile ./claude/sandbox-escape-guard.sh;
            }
          );
          force = true;
        };
      }
    )
  ];
}
