{
  config,
  lib,
  ...
}: {
  options.modules.windows-app.enable = lib.mkEnableOption "Windows App";

  config = lib.mkIf config.modules.windows-app.enable {
    homebrew.casks = ["windows-app"];
  };
}
