{
  config,
  lib,
  pkgs,
  user,
  ...
}: let
  cfg = config.modules.tmux;

  # Grouped, searchable keybinding cheatsheet. Built from `list-keys -N`
  # (only bindings that carry a description, with the real prefix shown) so it
  # tracks the live config instead of a hand-maintained copy. Entries are
  # bucketed by keyword in their description, then paged through less
  # (`/` to search, `q` to quit).
  keysScript = pkgs.writeShellScript "tmux-keys" ''
    awk=${pkgs.gawk}/bin/awk
    tab=$'\t'
    {
      tmux list-keys -N | ${pkgs.gnugrep}/bin/grep -vE 'Select window [0-9]$'
      # Not covered by list-keys -N: the 0-9 rows collapsed above, and the
      # root-table vim-tmux-navigator bindings (no prefix needed).
      # Same "<prefix> <key> <description>" shape as tmux's rows ("-" = no
      # prefix) so the final awk can lay everything out in uniform columns.
      printf '%s\n' \
        'C-Space 0-9 Select window by number' \
        '- C-h/j/k/l Move between panes and Neovim splits'
    } | $awk '
      # Keys pulled into the Essentials group, in display order. Matched on
      # the key column only, so the descriptions still come from tmux.
      BEGIN {
        n = split("C-h/j/k/l c \" % * z x n p , 0-9 w s [ d R ?", E, " ")
        for (i = 1; i <= n; i++) rank[E[i]] = i
      }
      {
        split($0, f, " ")
        d = tolower($0); g = 6; idx = 0
        if (f[2] in rank) { g = 1; idx = rank[f[2]] }
        else if (d ~ /pane|split|layout|zoom/) g = 3
        else if (d ~ /window/)                 g = 2
        else if (d ~ /session|client/)         g = 4
        else if (d ~ /buffer|copy|paste/)      g = 5
        # Scroll/alert/reset keys mention "window" but are not window actions.
        if (g == 2 && d ~ /visible part|alert/) g = 6
        print g "\t" idx "\t" $0
      }' | sort -s -t "$tab" -k1,1n -k2,2n | $awk -F "$tab" '
      BEGIN { split("Essentials|Windows|Panes|Sessions|Copy & buffers|Other", h, "|") }
      $1 != last { printf "\n\033[1;34m%s\033[0m\n", h[$1]; last = $1 }
      {
        # $3 = "<prefix> <key> <description>": re-split so every row, ours
        # and the ones from tmux, shares the same columns.
        line = $3
        match(line, /^[^ ]+ +[^ ]+ +/)
        desc = substr(line, RLENGTH + 1)
        split(line, f, " ")
        if (f[1] == "-")
          # No prefix: the key takes the prefix and key columns (7 + 1 + 9).
          printf "  %-17s %s\n", f[2], desc
        else
          printf "  %-7s %-9s %s\n", f[1], f[2], desc
      }
    ' | ${pkgs.less}/bin/less -R
  '';
in {
  options.modules.tmux.enable = lib.mkEnableOption "tmux";

  config = lib.mkIf cfg.enable {
    home-manager.users.${user}.programs.tmux = {
      enable = true;
      package = pkgs.unstable.tmux;

      # C-Space instead of the default C-b: easier one-handed reach, and
      # doesn't collide with readline's C-b (back-char).
      shortcut = "Space";

      mouse = true;
      keyMode = "vi";
      terminal = "tmux-256color";
      # Sets both `base-index` (windows) and `pane-base-index` (panes).
      baseIndex = 1;
      escapeTime = 0;
      focusEvents = true;
      historyLimit = 50000;

      # Seamless C-h/j/k/l movement between tmux panes *and* Neovim splits.
      # Home-manager sources each plugin's script directly (no TPM needed),
      # so this alone is enough to get the is-vim-running-aware bindings —
      # paired with the nvim half of the same plugin in modules/shared/neovim.
      plugins = [pkgs.tmuxPlugins.vim-tmux-navigator];

      # Everything below has no first-class home-manager option (verified
      # against the module source), so it stays as raw tmux.conf.
      extraConfig = ''
        set -g renumber-windows on

        # True color + Kitty extended-keys passthrough. Without this, Ghostty
        # -> tmux -> Claude Code loses keys like Shift+Enter.
        set -as terminal-overrides ',*:RGB'
        set -g extended-keys always
        set -g extended-keys-format csi-u
        set -as terminal-features 'xterm*:extkeys'

        # Let programs inside tmux send escape sequences straight to the outer
        # terminal. Without this tmux swallows Claude Code's desktop-notification
        # sequences (OSC 9/777, wrapped in DCS passthrough), so Ghostty never
        # sees them and macOS shows nothing. `all` (not `on`) also forwards from
        # panes in background windows, i.e. a session finishing while you're
        # looking at another window.
        set -g allow-passthrough all

        # Popups default to a grey fill (bg=themedarkgrey); use the terminal's
        # own background instead so they blend in. Border keeps its fg colour.
        set -g popup-style "bg=default,fg=default"
        set -g popup-border-style "bg=default"

        # Same commands as the defaults; only the cheatsheet descriptions change
        # (tmux's own "split window vertically/horizontally" never says "pane"
        # and names the split line, not where the new pane ends up).
        bind-key -N "New pane below" '"' split-window
        bind-key -N "New pane to the right" '%' split-window -h

        # A rebuild rewrites this file but a running server keeps its old
        # config until told to re-read it. (R, not r: r is refresh-client.)
        bind-key -N "Reload tmux config" R source-file ~/.config/tmux/tmux.conf \; display-message "tmux config reloaded"

        # --- Floating popups ---
        # -N attaches a description so the binding shows up in the cheatsheet.
        bind-key -N "Pick a session/window/pane (popup)" s display-popup -E -w 80% -h 80% "tmux choose-tree -Zs"
        bind-key -N "Show this keybinding cheatsheet (popup)" '?' display-popup -E -w 90% -h 80% "${keysScript}"
      '';
    };
  };
}
