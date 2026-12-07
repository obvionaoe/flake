{
  config,
  lib,
  ...
}: {
  # modules/shared/claude-code already declares modules.claude-code.enable;
  # this module reads it and adds the Darwin-only half, plus one extra flag
  # for the desktop app. See modules/CLAUDE.md's coupled-module split.
  options.modules.claude-code.desktop.enable =
    lib.mkEnableOption "the Claude Desktop cask"
    // {
      default = true;
      # Hosts whose MDM (e.g. JumpCloud on `work`) already installs and
      # updates Claude Desktop set this to false: letting Homebrew manage
      # the same .app would fight the MDM copy.
    };

  #
  # Claude Desktop (the GUI chat app, distinct from the Claude Code CLI
  # installed by modules/shared/claude-code) has no nixpkgs package on any
  # platform — it's a proprietary Electron app, cask-only, same tier-3
  # case as modules/darwin/spotify.
  config = lib.mkIf (config.modules.claude-code.enable && config.modules.claude-code.desktop.enable) {
    homebrew.casks = ["claude"];
  };
}
