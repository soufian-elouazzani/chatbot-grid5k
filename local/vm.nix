{ nixpkgs ? builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/refs/tags/24.11.tar.gz";
  }
}:

let
  pkgs = import nixpkgs {};
  nixosSystem = import "${nixpkgs}/nixos/lib/eval-config.nix";

  vmConfig = nixosSystem {
    system = builtins.currentSystem;
    modules = [
      "${nixpkgs}/nixos/modules/virtualisation/qemu-vm.nix"
      ({ config, pkgs, ... }: {
        system.stateVersion = "23.11";
        services.getty.autologinUser = "root";

        # A small model needs more RAM and disk than the prototype.
        # The weights are downloaded at first boot, not stored in the Nix closure.
        virtualisation.memorySize = 4096;
        virtualisation.diskSize = 8192;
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

        systemd.services.two-roles = {
          description = "Chat page in front of Ollama";
          after = [ "network.target" "ollama-model-loader.service" ];
          requires = [ "ollama-model-loader.service" ];
          wantedBy = [ "multi-user.target" ];
          environment = {
            OLLAMA = "1";
            OLLAMA_MODEL = "qwen2.5:0.5b";
          };
          serviceConfig = {
            ExecStart = "${pkgs.python3}/bin/python3 ${./two_roles.py}";
            Restart = "on-failure";
            RestartSec = 1;
          };
        };

        systemd.services.chat-proxy = {
          description = "Forward VM IPv4 10.0.2.15:8080 to local chat 127.0.0.1:8080";
          after = [ "two-roles.service" "network.target" ];
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            ExecStart = "${pkgs.socat}/bin/socat TCP4-LISTEN:8080,bind=10.0.2.15,fork,reuseaddr TCP4:127.0.0.1:8080";
            Restart = "on-failure";
            RestartSec = 1;
          };
        };
      })
    ];
  };
in
vmConfig.config.system.build.vm
