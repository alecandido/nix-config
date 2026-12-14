{
  user = "alessandro";

  extraHomeModules = [
    ./tools.nix
    ./niri.nix
    ({
      config,
      inputs,
      ...
    }: {
      imports = ["${inputs.self}/home/remote-apps.nix"];

      plan = {
        amenities.enable = true;
        dconf = {
          enable = !config.plan.niri.enable;
        };
        neovim = {
          enable = true;
          lsp = true;
        };
        tex.enable = true;
      };
    })
  ];
}
