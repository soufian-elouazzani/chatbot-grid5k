# Two Grid'5000 roles.
# chat runs Open WebUI on the CPU node.
# inference runs Ollama on the GPU node.
# Model weights stay in /tmp, outside the image.
{ pkgs, ... }:
{
  roles = {
    inference = { ... }: {
      nixpkgs.config.allowUnfree = true;

      # larochette, where the model was measured, has AMD GPUs.
      # A NVIDIA node such as chuc needs "cuda" instead of "rocm".
      services.ollama = {
        enable = true;
        acceleration = "rocm";
        host = "0.0.0.0";
        port = 11434;
        models = "/tmp/ollama-models";
        loadModels = [ "qwen3:8b" ];
      };

      networking.firewall.allowedTCPPorts = [ 11434 ];

      systemd.tmpfiles.rules = [
        "d /tmp/ollama-models 0755 root root -"
      ];
    };

    chat = { ... }: {
      services.open-webui = {
        enable = true;
        host = "127.0.0.1";
        port = 8080;
        environment = {
          OLLAMA_API_BASE_URL = "http://inference:11434";
          OLLAMA_BASE_URL = "http://inference:11434";
        };
      };

      # The page is reached by an SSH tunnel, so it stays on localhost.
      networking.firewall.allowedTCPPorts = [ ];
    };
  };
}
