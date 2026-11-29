_: {
  config.my.hosts.thinkpad.hmModules = [
    (
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        home = config.home.homeDirectory;
        user = config.home.username;

        # Impermanence backing stores expose the same home tree again.
        homeRoots = [
          home
          "/persist${home}"
          "/mnt/@home/${user}"
        ];

        # Key material, relative to each home root. Mirrors the secret-path
        # protections of ~/.claude/settings.json. Rule targets are plain paths
        # (no globs), so Claude Code's per-project .env/.envrc patterns have no
        # equivalent here.
        secretSubpaths = [
          ".ssh"
          "ssh_dms"
          ".config/sops"
          ".config/sops-nix"
          ".local/secrets"
          ".local/share/keyrings"
          ".gnupg"
        ];

        secretPaths = lib.concatMap (root: map (p: "${root}/${p}") secretSubpaths) homeRoots ++ [
          "/persist/sops"
          # UID 1000 matches the Claude Code and OpenCode deny lists.
          "/run/user/1000/secrets"
          "/run/user/1000/secrets.d"
        ];

        # Build caches the agent may write to from inside the sandbox.
        cachePaths = map (p: "${home}/${p}") [
          ".cache/nix"
          ".cache/uv"
          ".local/share/uv"
          ".cache/pnpm"
          ".local/share/pnpm"
        ];

        # Passed with --settings so it applies to every session but is never
        # written back. ~/.gemini/antigravity-cli/settings.json stays mutable
        # for state the CLI saves itself (/model, trusted workspaces, ...).
        settings = pkgs.writeText "antigravity-cli-settings.json" (
          builtins.toJSON {
            # No "$schema" key: --settings rejects it as an unknown setting.
            # Auto mode with the terminal sandbox, like Claude Code's
            # defaultMode = "auto" plus sandbox.enabled.
            agentMode = "auto";
            enableTerminalSandbox = true;
            toolPermission = "proceed-in-sandbox";
            notifications = true;
            colorScheme = "terminal";
            showFeedbackSurvey = false;
            permissions = {
              allow = [
                "command(ls)"
                "command(find)"
                # Sandbox network allowlist; read_url covers subdomains.
                "read_url(github.com)"
                # Mounted read-only in the sandbox; secrets are denied below.
                "read_file(/persist${home})"
                "read_file(/mnt/@home/${user})"
              ]
              ++ map (p: "write_file(${p})") cachePaths;
              # Claude Code's autoMode soft_deny entries.
              ask = [
                "command(nixos-rebuild switch)"
                "command(regex:just esprimo-finance-.*)"
                "command(just esprimo-paperless-superuser)"
              ];
              # Deny beats allow; denying read_file also blocks write_file.
              deny = map (p: "read_file(${p})") secretPaths;
            };
          }
        );

        agy = pkgs.symlinkJoin {
          name = "antigravity-cli-with-settings";
          paths = [ pkgs.antigravity-cli ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram "$out/bin/agy" --add-flags "--settings ${settings}"
          '';
        };
      in
      {
        # Unfree; prompts and workspace contents are processed by Google's cloud.
        home.packages = [ agy ];

        home.sessionVariables = {
          AGY_CLI_AUTO_COMPACT_OVERRIDE = "150K";
        };

        # Same global conventions Claude Code gets via ~/.claude/CLAUDE.md.
        home.file.".gemini/AGENTS.md".source = ../../programs/claude/CLAUDE.md;

        # Sign-in, conversations and the mutable settings.json live here.
        home.persistence."/persist".directories = [ ".gemini" ];
      }
    )
  ];
}
