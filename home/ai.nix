{
  inputs,
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.plan.ai;
  token = config.age.secrets.llm-qrc-token.path;
  url = config.age.secrets.llm-qrc-url.path;
  # geminiToken = config.age.secrets.gemini-token.path;

  # copilot using the qwen/qrc backend
  copilotQrc = pkgs.writeShellScriptBin "copilot-qrc" ''
    export COPILOT_PROVIDER_TYPE="openai"
    export COPILOT_PROVIDER_BASE_URL="$(cat ${url})/api/v1"
    export COPILOT_PROVIDER_API_KEY=$(cat ${token})
    export COPILOT_MODEL="barrydeen/Qwen3.8-27B-AWQ-4bit"
    export COPILOT_PROVIDER_MAX_PROMPT_TOKENS=229376
    export COPILOT_PROVIDER_MAX_OUTPUT_TOKENS=32768
    exec copilot --model "$COPILOT_MODEL" "$@"
  '';

  # trimFirst = x: builtins.substring 1 (builtins.stringLength x - 1) x;

  agySettings = {
    # modelProvider = "gemini";
    colorScheme = "terminal";
  };
in {
  options.plan.ai.copilot.enable = lib.mkEnableOption "GitHub Copilot CLI and copilot-qrc";

  config = {
    programs.github-copilot-cli = lib.mkIf cfg.copilot.enable {
      enable = true;
      mutableSettings = true;
      settings = {
        editorMode = "vim";
      };
    };

    home.activation.updateAntigravitySettings = let
      settings = config.home.homeDirectory + "/.gemini/antigravity-cli/settings.json";
      jsonUpdate = builtins.toJSON agySettings;
      tmp = "/tmp/hm-activate-antigravity-settings";
    in (lib.hm.dag.entryAfter ["writeBoundary"] ''
      $DRY_RUN_CMD mkdir -p "${config.home.homeDirectory}/.gemini/antigravity-cli"
      if [ ! -s "${settings}" ]; then
          echo "{}" > "${settings}"
      fi
      ${lib.getExe pkgs.jq} -s '.[0] * .[1]' "${settings}" <(echo '${jsonUpdate}') > "${tmp}"
      mv "${tmp}" "${settings}"
    '');

    age.secrets = {
      llm-qrc-url = {
        file = inputs.secrets.llm-qrc-url;
        enable = cfg.copilot.enable;
      };
      llm-qrc-token = {
        file = inputs.secrets.llm-qrc-token;
        enable = cfg.copilot.enable;
      };
      gemini-token.file = inputs.secrets.gemini-token;
    };

    home.packages =
      [
        pkgs.antigravity-cli
        pkgs.claude-code
      ]
      ++ lib.optional cfg.copilot.enable copilotQrc;

    # programs.nushell.extraEnv = ''
    #   # trim the first character for both, since it is intended for Bash, and it is a $
    #   $env.GEMINI_API_KEY = (open --raw ${trimFirst geminiToken});
    # '';
  };
}
