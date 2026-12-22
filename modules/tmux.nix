{ pkgs, lib, config, ... }:
let
  cfg = config.custom.tmux;
  statusRight = if pkgs.stdenv.hostPlatform.isDarwin
    then "#(/opt/homebrew/bin/smctemp -c)°"
    else "";
  statusInterval = if pkgs.stdenv.hostPlatform.isDarwin then 2 else 15;
in
{
  options.custom.tmux.statusPosition = lib.mkOption {
    type = lib.types.str;
    default = "bottom";
    description = "Position of the tmux status bar (top or bottom)";
  };

  config.programs.tmux = {
    enable = true;
    extraConfig = ''
      set -g default-terminal "tmux-256color"
      set -sg escape-time 5
      set -g allow-passthrough on
      set -g extended-keys on
      set -g extended-keys-format csi-u

      bind -n M-k select-pane -U
      bind -n M-j select-pane -D
      bind -n M-h select-pane -L
      bind -n M-l select-pane -R

      bind -n M-Left previous-window
      bind -n M-Right next-window

      set-window-option -g mode-keys vi

      set -g status-position ${cfg.statusPosition}

      # Statusbar styling
      set -g status-style 'fg=default,bg=default'
      set -g status-left-style 'fg=default,bg=default'
      set -g status-right-style 'fg=default,bg=default'
      set -g window-status-style 'fg=default,bg=default'
      set -g window-status-current-style 'fg=default,bg=default'
      set -g window-status-last-style 'fg=default,bg=default'
      set -g status-left '#S | '
      set -g status-left-length 20

      # Right: CPU temperature (macOS only)
      set -g status-right "${statusRight}"
      set -g status-interval ${toString statusInterval}

      # Window list: minimal format
      set -g window-status-format '#W '
      set -g window-status-current-format '#[bold]#W '
      set -g window-status-separator ""

      set -g popup-border-lines rounded

      set-option -g default-shell "${pkgs.fish}/bin/fish"
      set-option -g default-command "${pkgs.fish}/bin/fish -i"

      # toggle lazygit pane in current directory
      bind-key l display-popup -E -d "#{pane_current_path}" -w 90% -h 90% "lazygit"
      bind-key t display-popup -E -d "#{pane_current_path}" -w 90% -h 90% "wt exit"

      # open new windows in current path
      # Use -a to insert the new window after the current window (avoids
      # re-used numeric ids causing windows to appear in the middle).
      bind-key c new-window -a -c "#{pane_current_path}"
      bind-key N new-session
      # bind -n C-t new-window -c "#{pane_current_path}"
      bind -n C-w kill-window

      # split panes in current path
      bind-key '"' split-window -v -c "#{pane_current_path}"
      bind-key % split-window -h -c "#{pane_current_path}"

      set -g mouse on

      unbind-key -n C-r

      # rename window with Ctrl+b r
      bind-key r command-prompt -I "#W" "rename-window '%%'"
      # rename session with Ctrl+b R
      bind-key R command-prompt -I "#S" "rename-session '%%'"

      set-window-option -g automatic-rename on
      # Show current command if running (unless it's a shell), otherwise show directory basename
      set-window-option -g automatic-rename-format '#{?#{m|r:^(fish|zsh|bash|sh)$,#{pane_current_command}},#{b:pane_current_path},#{pane_current_command}}'
    '';
  };
}
