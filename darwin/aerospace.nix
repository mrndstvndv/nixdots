{ lib, pkgs, ... }:
let
  tomlFormat = pkgs.formats.toml { };
  aerospaceConfig = tomlFormat.generate "aerospace.toml" {
    after-login-command = [ ];
    config-version = 2;
    persistent-workspaces = [
      "1"
      "2"
      "3"
      "4"
      "5"
      "6"
      "7"
      "8"
      "9"
    ];
    start-at-login = false;

    mode.main.binding = {
      alt-enter = "exec-and-forget open -b com.superlogical.rex";

      alt-1 = "workspace 1";
      alt-2 = "workspace 2";
      alt-3 = "workspace 3";
      alt-4 = "workspace 4";
      alt-5 = "workspace 5";
      alt-6 = "workspace 6";
      alt-7 = "workspace 7";
      alt-8 = "workspace 8";
      alt-9 = "workspace 9";

      alt-shift-1 = "move-node-to-workspace 1";
      alt-shift-2 = "move-node-to-workspace 2";
      alt-shift-3 = "move-node-to-workspace 3";
      alt-shift-4 = "move-node-to-workspace 4";
      alt-shift-5 = "move-node-to-workspace 5";
      alt-shift-6 = "move-node-to-workspace 6";
      alt-shift-7 = "move-node-to-workspace 7";
      alt-shift-8 = "move-node-to-workspace 8";
      alt-shift-9 = "move-node-to-workspace 9";

      alt-h = "focus left";
      alt-j = "focus down";
      alt-k = "focus up";
      alt-l = "focus right";

      alt-shift-space = "layout floating tiling";

      alt-shift-semicolon = "mode service";
    };
    mode.service.binding = {
      esc = [
        "reload-config"
        "mode main"
      ];
      down = "volume down";
      up = "volume up";
    };
  };
in
{
  # LaunchAgent is managed by nix-darwin's launchd.user.agents.aerospace in
  # flake.nix so macOS TCC attributes Accessibility permission to AeroSpace.app.
  home.packages = [ pkgs.aerospace ];

  # Copy the config as a real file on the local Data volume rather than a
  # /nix/store symlink: AeroSpace launches at login before /nix/store mounts
  # and would otherwise silently fall back to default-config.toml.
  home.activation.aerospaceConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.config/aerospace"
    run install -m 644 "${aerospaceConfig}" "$HOME/.config/aerospace/aerospace.toml"
  '';
}
