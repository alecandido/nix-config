{lib, ...}: {
  programs.kitty.font.size = lib.mkForce 13;
  programs.ghostty.settings.font-size = lib.mkForce 13;
}
