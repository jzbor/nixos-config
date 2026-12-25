{ inputs, pkgs, ... }:

let
  libCf = import (inputs.cf + /libpkgs.nix) pkgs;
in {
  environment.systemPackages = [
    # pi harness
    (libCf.snowboxWrap pkgs.pi-coding-agent {
      enableExtendedPackages = true;

      extraPackages = with pkgs; [
        python3Minimal
        lix
      ];

      extraEnv = {
        PI_CODING_AGENT_DIR="$XDG_CONFIG_HOME/pi";
        PI_CODING_AGENT_SESSION_DIR="$XDG_DATA_HOME/pi-sessions";
      };

      extraPaths = [
        "$XDG_CONFIG_HOME/pi"
        "$XDG_DATA_HOME/pi-sessions"
      ];

      extraRoPaths = [
        "$HOME/.gitconfig"
      ];

      shareCwd = true;
      nix = true;
      setsid = false;
    })
  ];

  systemd.services.llama-cpp.environment = {
    XDG_CACHE_HOME = "/var/cache/llama-cpp";
    MESA_SHADER_CACHE_DIR = "/var/cache/llama-cpp";
  };

  services.llama-cpp = {
    enable = true;
    package = pkgs.llama-cpp-vulkan;

    settings = {
      port = 8076;

      models-max = 1;
      sleep-idle-seconds = 300;
      cache-ram = 0;

      # Takes care of downloading if model not present
      models-preset = let
        qwenDefaults = {
          hf-repo = "unsloth/Qwen4-35B-A3B-GGUF:UD-IQ3_XXS";
          jinja = true;
          n-gpu-layers = 99;
          override-tensor = "per_layer_token_embd=CPU";
          load-mode = "mmap";
          lazy-mode = "on";
          parallel = 1;
          flash-attn = "on";
          cache-type-k = "q4_0";
          cache-type-v = "q4_0";
          ctx-size = 262144 / 2;
          no-mmproj = true;
        };
      in (pkgs.formats.ini { }).generate "models-preset.ini" {
        "Qwen4-35B-A3B-pi" = qwenDefaults // {
          temp = "1.0";
          top-p = "0.95";
          top-k = 20;
          min-p = "0.0";
        };

        "Qwen4-35B-A3B-dumb" = qwenDefaults // {
          reasoning = "off";
          temp = "0.7";
          top-p = "0.8";
          top-k = 20;
          min-p = "0.0";
          presence-penalty = "1.5";
        };

        "Qwen4-35B-A3B-think" = qwenDefaults // {
          reasoning = "on";
          reasoning-effort = "low";  # alternatives: low, high, xhigh
          temp = "1.0";
          top-p = "0.95";
          top-k = 20;
          min-p = "0.0";
        };

        "Qwen3.5-9B-Q4_K_XL" = {
          hf-repo = "unsloth/Qwen3.5-9B-GGUF:UD-Q4_K_XL";

          parallel = 2;
          n-gpu-layers = 99;
          ctx-size = 262144 / 2;
          jinja = true;
          flash-attn = "on";
          cache-type-k = "q4_0";
          cache-type-v = "q4_0";

          temp = "0.6";
          top-p = "0.95";
          top-k = 20;
          min-p = "0.0";
          presence-penalty = "1.5";
        };

        "Qwen3.5-9B-IQ3_XSS" = {
          hf-repo = "unsloth/Qwen3.5-9B-GGUF:UD-IQ3_XXS";

          parallel = 2;
          n-gpu-layers = 99;
          ctx-size = 262144 / 2;
          jinja = true;
          flash-attn = "on";
          cache-type-k = "q4_0";
          cache-type-v = "q4_0";

          temp = "0.6";
          top-p = "0.95";
          top-k = 20;
          min-p = "0.0";
          presence-penalty = "1.5";
        };
      };
    };
  };

  # Unload idle models every 15 minutes
  systemd.timers."llama-cpp-unload-idle" = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "15m";
      OnUnitActiveSec = "15m";
      Unit = "llama-cpp-unload-idle.service";
    };
  };
  systemd.services."llama-cpp-unload-idle" = {
    script = ''
      set -eu
      ${pkgs.curl}/bin/curl -sS localhost:8076/models \
        | ${pkgs.jq}/bin/jq -r '.data[] | select(.status.value == "sleeping") | .id' \
        | ${pkgs.findutils}/bin/xargs -I{} ${pkgs.curl}/bin/curl -sS --json '{"model":"{}"}' localhost:8076/models/unload?wait=1
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "root";
    };
  };
}
