{ config, pkgs, ... }:

let
  statusLine = pkgs.writeShellScript "antigravity-statusline" ''
    ${pkgs.jq}/bin/jq -r '
      def compact:
        if . >= 1000000 then "\((. / 100000 | round) / 10)M"
        elif . >= 1000 then "\((. / 100 | round) / 10)k"
        else tostring
        end;

      def snap_window($est):
        ([128000, 200000, 256000, 400000, 512000, 1000000, 1048576]
          | map({ v: ., d: ((. - $est) | fabs) / . })
          | min_by(.d)) as $best
        | if $best.d <= 0.08 then $best.v
          else (($est / 1000 | round) * 1000)
          end;

      .context_window as $context
      | select($context.used_percentage != null)
      | (if $context.current_usage != null then
          ($context.current_usage.input_tokens // 0)
          + ($context.current_usage.cache_creation_input_tokens // 0)
          + ($context.current_usage.cache_read_input_tokens // 0)
          + ($context.current_usage.output_tokens // 0)
         else
          ($context.total_input_tokens // 0) + ($context.total_output_tokens // 0)
         end) as $used
      | (if ($context.used_percentage > 0 and $used > 0) then
          snap_window($used * 100 / $context.used_percentage)
         else
          ($context.context_window_size // 0)
         end) as $limit
      | "ctx \($used | compact)/\($limit | compact) \((($context.used_percentage * 10 | round) / 10))%"
    '
  '';
in
{
  home.file = {
    ".gemini/antigravity-cli/settings.json".force = true;
    ".gemini/antigravity-cli/settings.json".text = builtins.toJSON {
      allowNonWorkspaceAccess = true;
      editor = "nvim";
      enableTelemetry = false;
      model = "Gemini Neon (Medium)";
      notifications = true;
      showFeedbackSurvey = false;
      statusLine = {
        type = "command";
        command = "${statusLine}";
        enabled = true;
        stack_with_default = true;
      };
      toolPermission = "always-proceed";
      trustedWorkspaces = [
        "/Volumes/realme/Dev/chobi"
        "${config.home.homeDirectory}/Library/Application Support/worktree-tui/Volumes-realme-Dev-chobi/splash-fix"
        "/Volumes/realme/Dev/KernelMan"
        "${config.home.homeDirectory}/Downloads"
        "/Volumes/realme/Dev/kiyoko"
        "${config.home.homeDirectory}/.copilot/repos/copilot-worktrees/Search/crimera-shiny-fiesta"
        "${config.home.homeDirectory}/Library/Application Support/worktree-tui/Volumes-realme-Dev-chobi/navigation-3"
        "${config.home.homeDirectory}/Library/Application Support/worktree-tui/Volumes-realme-Dev-Search/nav3"
        config.home.homeDirectory
        "/Volumes/realme/Dev/Search"
        "/Volumes/realme/Dev/expressive-design"
        "/Volumes/realme/Dev/TextGrab"
        "${config.home.homeDirectory}/.config/nixdots"
        "/Volumes/realme/Dev/prism-offline-patcher"
        "/Volumes/realme/Dev/termux-app"
        "/Volumes/realme/Dev/build-ladybird-macos"
        "/Volumes/realme/Dev/termux-ghostty"
        "${config.home.homeDirectory}/Library/Application Support/worktree-tui/Volumes-realme-Dev-termux-ghostty/url-parsing"
        "/Volumes/realme/Dev/piko"
        "/Volumes/realme/Dev/ARSCLib"
        "/Volumes/realme/Dev"
        "/Volumes/realme/Dev/ecto-v2"
        "/Volumes/realme/Dev/ecto-rs"
        "/Volumes/realme/Dev/dsh"
        "/Volumes/realme/Dev/piko-x-lite"
        "/Volumes/realme/Dev/twitter-analysis/apks"
        "/Volumes/realme/Dev/pi"
      ];
    };

    # Register shared skill dirs outside the default discovery paths
    ".gemini/config/skills.json".text = builtins.toJSON {
      entries = [
        { path = "${config.home.homeDirectory}/.agents/skills"; }
      ];
    };
  };
}
