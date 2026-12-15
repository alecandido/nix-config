{
  lib,
  pkgs,
  ...
}: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./kanata.nix
  ];

  plan.desktop = "niri";
  plan.apps = {
    zoom.enable = true;
    teams.enable = true;
    spotify.enable = true;
  };

  # Early KMS for Intel UHD Graphics 630
  boot.initrd.kernelModules = ["i915"];

  # Graphics and 32-bit driver compatibility
  hardware.graphics.enable32Bit = true;

  hardware.bluetooth = {
    enable = true;
    # BlueZ 5.88 fixes cached A2DP endpoints and stale connection states.
    package =
      if lib.versionOlder pkgs.bluez.version "5.88"
      then
        pkgs.bluez.overrideAttrs (old: {
          version = "5.88";
          src = pkgs.fetchurl {
            url = "https://www.kernel.org/pub/linux/bluetooth/bluez-5.88.tar.xz";
            hash = "sha256-aVLDnrX4sO5xLMUKs7z/A74XxBDdl8pkD0hJ2aFlO6M=";
          };
          # Drop the superseded upstream fix and adapt the readline build fix.
          patches =
            builtins.filter (
              patch:
                !(lib.isDerivation patch && patch.name == "fix-uuid-discovery-segfault")
                && !(lib.hasSuffix "/lreadline.patch" (toString patch))
            )
            old.patches;
          postPatch =
            old.postPatch
            + ''
              substituteInPlace Makefile.tools \
                --replace-fail '-lreadline' '$(READLINE_LIBS)'
              substituteInPlace configure.ac \
                --replace-fail 'AC_CHECK_HEADERS(readline/readline.h, enable_readline=yes,
                              AC_MSG_ERROR(readline header files are required))' \
                               'PKG_CHECK_MODULES([READLINE], [readline], enable_readline=yes)'
            '';
          # The deprecated gatttool was removed upstream in 5.88.
          postInstall = lib.replaceStrings ["install -Dm755 attrib/gatttool $out/bin/gatttool"] [""] old.postInstall;
        })
      else pkgs.bluez;
  };

  services.fstrim.enable = true;
  services.tailscale.openFirewall = true;
  zramSwap.enable = true;

  users.users.alessandro.extraGroups = [
    "audio"
    "i2c"
    "video"
  ];

  # Ensures binary blobs for Wi-Fi, Bluetooth, and GPU are present
  hardware.enableRedistributableFirmware = true;

  # Avoid high-bitrate A2DP codecs (aptx_hd/ldac) that saturate the shared
  # RTL8821CU nano dongle alongside the Bluetooth Keychron K12 keyboard.
  services.pipewire.wireplumber.extraConfig."51-bluez-aac" = {
    "monitor.bluez.properties" = {
      "bluez5.codecs" = ["aac" "aptx" "sbc_xq" "sbc"];
    };
  };

  # Harden the TP-Link Archer T2UB Nano (RTL8821CU) against BT/Wi-Fi hiccups.
  boot.extraModprobeConfig = ''
    options btusb enable_autosuspend=0
    options rtw88_core disable_lps_deep=y
  '';

  # TODO: Check if the in-kernel rtw88_8821cu driver is stable for the TP-Link
  # Archer T2UB Nano Wi-Fi dongle; if not, fall back to boot.extraModulePackages
  # with rtl8821cu (overriding installTargets = ["modules_install"] for kmodigest)
  # and blacklist rtw88_8821cu / rtl8xxxu.
}
