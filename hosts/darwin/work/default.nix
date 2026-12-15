{user, ...}: {
  nixpkgs.hostPlatform = "aarch64-darwin";
  system.primaryUser = "user";

  modules = {
    zsh.enable = true;
    zoxide.enable = true;
    git = {
      enable = true;
      # This host's identity is a real name + employer address, which must never
      # be committed to this public repo — it lives in an untracked file that
      # scripts/bootstrap.sh prompts for and writes on first run.
      identityFile = "~/.config/git/identity";
      # Repos under ~/.flake and ~/personal authenticate with the personal
      # key, matching their public commit identity.
      personalSshKey = "~/.ssh/personal";
    };
    # This host's ssh-agent holds a work key alongside the personal one used
    # to push to public repos like this flake. Without defaultIdentityFile,
    # plain git@github.com just offers whatever the agent happens to hold —
    # confirmed live to silently authenticate as the personal obvionaoe
    # identity instead of the work one whenever the personal key was the one
    # actually loaded, with no error or warning to notice it by. Pinning
    # plain git@github.com to the work key here makes that deterministic
    # regardless of agent state; repos that need the personal key get it from
    # modules.git.personalSshKey above.
    ssh = {
      enable = true;
      defaultIdentityFile = "~/.ssh/work";
    };
    direnv.enable = true;
    ghostty.enable = true;
    tmux.enable = true;
    # neovim is intentionally off on this host for now; the module stays in the
    # repo and other hosts keep using it.
    touchIdSudo.enable = true;
    skhd.enable = true;
    wheelclick.enable = true;
    twingate.keepAlive = true;
    keeper.keepAlive = true;
    agents.enable = true;
    decant.enable = true;
    aps.enable = true;
    vscode.enable = true;
    nodejs.enable = true;
    bitwarden.enable = true;
    gnupg.enable = true;
    secretspec.enable = true;
    spotify.enable = true;
    discord.enable = true;
    ungoogled-chromium.enable = true;
    openlogi.enable = true;
    nix-gc.enable = true;

    fonts.enable = true;
    macos-defaults.enable = true;
    eza.enable = true;
    bat.enable = true;
    fzf.enable = true;
    btop.enable = true;
    atuin.enable = true;
    gh.enable = true;
    asana-cli.enable = true;
    auth0-cli.enable = true;
    forgit.enable = true;
    cli-misc.enable = true;
    pkgs-update.enable = true;
    llmfit.enable = true;
    security-tools.enable = true;

    kubernetes = {
      enable = true;
      linting.enable = true;
      extras.enable = true;
    };
    terraform = {
      enable = true;
      linting.enable = true;
    };
    cloud.enable = true;
    containers = {
      enable = true;
      # Docker Desktop is provisioned outside the flake on this Mac, so
      # Homebrew must not manage it and nothing here should relaunch it.
      docker-desktop.enable = false;
      scanning.enable = true;
    };
    go.enable = true;
    python.enable = true;
    jdk.enable = true;
    nixd.enable = true;
    data-processors.enable = true;
    formatters.enable = true;
    databases.enable = true;

    firefox.enable = true;
    obsidian.enable = true;
    soloterm.enable = true;
    scratchpad.enable = true;
    # JumpCloud installs and updates Linear in /Applications on this Mac; a
    # second nix copy would just be a duplicate bundle with the same app id.
    linear.enable = false;
    headroom-proxy.enable = false;
  };

  # Slack, Twingate and Keeper are provisioned by the company MDM (JumpCloud)
  # as vendor .pkg installs, not Mac App Store apps and not Homebrew casks.
  # `homebrew.onActivation.cleanup = "zap"` only removes what Homebrew itself
  # installed, so these are untouched — deliberately do NOT declare them in
  # homebrew.casks (that would make brew adopt/replace the MDM-managed copy)
  # or homebrew.masApps (they're no longer App Store apps, so `mas` would try
  # to re-install them on every rebuild).

  # JumpCloud installs and updates Claude Desktop on this Mac, so Homebrew
  # must not manage the same .app (the CLI from modules/shared/claude-code is
  # unaffected).
  modules.claude-code.desktop.enable = false;

  home-manager.users.${user}.home.sessionVariables.ODK_ALLOW_GH_TOKEN_FALLBACK = "true";

  system.stateVersion = 7;
}
