{ nixpkgs ? <nixpkgs> }:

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

        virtualisation.memorySize = 1024;
        virtualisation.cores = 2;
        virtualisation.forwardPorts = [
          { from = "host"; host.port = 8080; guest.port = 8080; }
        ];

        networking.firewall.enable = false;

        systemd.services.two-roles = {
          description = "Prototype two roles (chat and inference)";
          after = [ "network.target" ];
          wantedBy = [ "multi-user.target" ];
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
