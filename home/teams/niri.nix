{
  config,
  lib,
  ...
}: {
  config = lib.mkIf (config.plan.teams.enable && config.plan.niri.enable) {
    plan.niri.extraConfig = lib.mkAfter (
      builtins.replaceStrings
      ["\"4-comms\""]
      [(builtins.toJSON config.plan.niri.commsWorkspace)]
      (builtins.readFile ./niri.kdl)
    );
  };
}
