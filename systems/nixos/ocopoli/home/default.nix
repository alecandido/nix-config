{
  user = "alessandro";

  extraHomeModules = [
    ./tools.nix
    ./niri.nix
    ({config, ...}: {
      plan = {
        amenities.enable = true;
        qibocamp.enable = true;
        dconf = {
          enable = !config.plan.niri.enable;
        };
        neovim = {
          enable = true;
          lsp = true;
        };
        tex.enable = false;
      };
    })
  ];
}
