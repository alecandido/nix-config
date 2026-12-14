{
  lib,
  pkgs,
  ...
}: let
  wallpaper = "/home/alessandro/.config/background";
  initWallpaper = pkgs.writeShellApplication {
    name = "noctalia-init-wallpaper";
    runtimeInputs = [pkgs.noctalia pkgs.coreutils];
    text = ''
      for _ in $(seq 1 20); do
        if current="$(noctalia msg wallpaper-get 2>/dev/null)"; then
          case "$current" in
            "" | */share/noctalia/assets/noctalia-wallpaper.png)
              noctalia msg wallpaper-set ${lib.escapeShellArg wallpaper}
              ;;
          esac
          exit 0
        fi
        sleep 0.25
      done
    '';
  };
in {
  # Exact EDID identity from this host. Confirm with `niri msg outputs`;
  # connector names can change across ports/cables.
  plan.niri = {
    singleMonitorWorkspaces = true;
    desktopLayouts.default = ./desktop-layout.json;
    noctaliaSettings = {
      shell.avatar_path = "/home/alessandro/.config/avatar";
      lockscreen.wallpaper = wallpaper;
    };
    extraConfig = ''
      output "Dell Inc. DELL S2722QC 4PD8MD3" {
          // Highest advertised refresh at 4K (60 Hz over DisplayPort).
          mode "3840x2160"
          scale 1.15
          transform "normal"
          position x=0 y=0
          focus-at-startup
      }
    '';
  };

  systemd.user.services.noctalia-init-wallpaper = {
    Unit = {
      Description = "Initialize Noctalia wallpaper from GNOME background if unset";
      After = ["noctalia.service"];
      PartOf = ["noctalia.service"];
      ConditionEnvironment = "WAYLAND_DISPLAY";
      ConditionPathExists = wallpaper;
    };
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe initWallpaper;
    };
    Install.WantedBy = ["noctalia.service"];
  };

  # Keep the existing dark preference without GNOME Shell-specific settings.
  dconf = {
    enable = true;
    settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
  };
}
