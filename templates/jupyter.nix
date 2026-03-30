{
  description = "Jupyter notebook development environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      python = pkgs.python3.withPackages (
        ps: with ps; [
          jupyter
          notebook
          ipykernel
          numpy
          pandas
          matplotlib
          # scipy
          # scikit-learn
        ]
      );
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = [
          python

          pkgs.pyright
          pkgs.ruff
        ];
      };
    };
}
