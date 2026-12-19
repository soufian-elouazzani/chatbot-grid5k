{
  description = "Open WebUI and Ollama images for Grid'5000";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";
    nxc.url = "git+https://gitlab.inria.fr/nixos-compose/nixos-compose.git";
  };

  outputs = { nixpkgs, nxc, ... }:
    let
      system = "x86_64-linux";
    in
    {
      packages.${system} = nxc.lib.compose {
        inherit nixpkgs system;
        composition = ./composition.nix;
      };

      devShells.${system}.default = nxc.devShells.${system}.nxcShell;
    };
}
