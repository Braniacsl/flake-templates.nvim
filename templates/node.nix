{
  description = "Node / TypeScript development environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          nodejs
          nodePackages.npm
          # nodePackages.yarn
          # nodePackages.pnpm

          nodePackages.typescript-language-server
          nodePackages.prettier

          # nodePackages.ts-node
        ];
      };
    };
}
