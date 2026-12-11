{ nixpkgs ? builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/refs/tags/24.11.tar.gz";
  }
}:

let
  nixosSystem = import "${nixpkgs}/nixos/lib/eval-config.nix";

  vmConfig = nixosSystem {
    system = builtins.currentSystem;
    modules = [
      "${nixpkgs}/nixos/modules/virtualisation/qemu-vm.nix"
      ({ ... }: {
        system.stateVersion = "23.11";
        services.getty.autologinUser = "root";

        # Ollama and Open WebUI need more RAM and disk than the prototype.
        # Model weights and Open WebUI accounts are downloaded at first boot,
        # not stored in the Nix closure.
        virtualisation.memorySize = 6144;
        virtualisation.diskSize = 12288;
        virtualisation.cores = 2;
        virtualisation.forwardPorts = [
          { from = "host"; host.port = 8080; guest.port = 8080; }
        ];

        networking.firewall.enable = false;

        # CPU only. The Grid'5000 image will select the GPU later.
        services.ollama = {
          enable = true;
          acceleration = false;
          loadModels = [ "qwen2.5:0.5b" ];
        };

        # QEMU delivers host port 8080 to the guest network interface,
        # so the page must listen beyond 127.0.0.1 inside this VM.
        services.open-webui = {
          enable = true;
          host = "0.0.0.0";
          port = 8080;
          environment = {
            OLLAMA_API_BASE_URL = "http://127.0.0.1:11434";
            OLLAMA_BASE_URL = "http://127.0.0.1:11434";
          };
        };

        systemd.services.open-webui = {
          after = [ "ollama.service" ];
          wants = [ "ollama.service" ];
        };
      })
    ];
  };
in
vmConfig.config.system.build.vm
