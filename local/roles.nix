{ pkgs ? import <nixpkgs> {} }:

let
  roles = {
    chat = {
      host = "127.0.0.1";
      port = 8080;
    };
    inference = {
      host = "127.0.0.1";
      port = 11434;
    };
  };
in
pkgs.writeShellScriptBin "run-two-roles" ''
  echo "Roles definis : chat (${roles.chat.host}:${toString roles.chat.port}) -> inference (${roles.inference.host}:${toString roles.inference.port})"
  exec ${pkgs.python3}/bin/python3 ${toString ./two_roles.py}
''
