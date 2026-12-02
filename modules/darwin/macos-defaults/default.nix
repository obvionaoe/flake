{
  config,
  lib,
  user,
  ...
}: let
  cfg = config.modules.macos-defaults;
in {
  options.modules.macos-defaults.enable = lib.mkEnableOption "macOS system defaults";

  # These options are all Darwin-only (`system.defaults.*`, `system.keyboard.*`),
  # so this module belongs in modules/darwin, not modules/shared — see
  # modules/CLAUDE.md. It's the declarative equivalent of the old flake's GNOME
  # dconf module (modules.gnome on the NixOS side, never ported here) plus its
  # keyd capslock remap.
  config = lib.mkIf cfg.enable {
    system.defaults = {
      NSGlobalDomain = {
        AppleInterfaceStyle = "Dark";
        ApplePressAndHoldEnabled = true; # accent popover
        InitialKeyRepeat = 15;
        KeyRepeat = 2;
        "com.apple.trackpad.scaling" = 1.0;
      };

      # com.apple.mouse.scaling has no typed NSGlobalDomain option in this
      # nix-darwin version (unlike trackpad.scaling above) — CustomUserPreferences
      # is the freeform escape hatch for defaults keys nix-darwin doesn't model.
      CustomUserPreferences.NSGlobalDomain."com.apple.mouse.scaling" = -1.0; # disable acceleration

      dock = {
        autohide = false;
        show-recents = false;
        tilesize = 48;
      };

      controlcenter.BatteryShowPercentage = true;

      finder = {
        AppleShowAllExtensions = true;
        FXDefaultSearchScope = "SCcf"; # search the current folder by default
        ShowPathbar = true;
        _FXShowPosixPathInTitle = true;
      };

      trackpad = {
        Clicking = true; # tap to click
        TrackpadRightClick = true;
        TrackpadThreeFingerDrag = false;
      };

      screencapture = {
        location = "~/Pictures/Screenshots";
        type = "png";
      };
    };

    # Old flake's keyd config did a dual-role overload (tap = Esc, hold = Ctrl).
    # macOS's built-in remap can only do a flat swap, not the tap/hold split —
    # flagging that as a known gap versus the old behavior.
    system.keyboard = {
      enableKeyMapping = true;
      remapCapsLockToControl = true;
    };

    system.activationScripts.postActivation.text = ''
      # Free Ctrl+Space for tmux's prefix: symbolic hotkey 60 is "Select the
      # previous input source" and grabs the chord before any app sees it.
      # Done with -dict-add rather than CustomUserPreferences because the latter
      # would overwrite the whole AppleSymbolicHotKeys dict, resetting every
      # other system shortcut; -dict-add touches only key 60. Must run before
      # activateSettings below so it takes effect without a logout.
      # The value must be an XML plist: the old-style `{ enabled = 0; ... }`
      # syntax stores every scalar as a *string* ("0", "32"), and macOS
      # silently ignores the entry unless enabled is a bool and the
      # parameters are integers.
      sudo -u ${user} defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 60 \
        '<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>262144</integer></array><key>type</key><string>standard</string></dict></dict>'

      # Following line should allow us to avoid a logout/login cycle when changing settings
      sudo -u ${user} /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

      # nix-darwin's power.sleep.display (systemsetup -setDisplaySleep) only
      # ever affects AC power, even run manually with sudo — verified it
      # silently leaves battery's value untouched. pmset -b/-c set each power
      # source independently and actually work.
      pmset -b displaysleep 5
      pmset -c displaysleep 10
    '';
  };
}
