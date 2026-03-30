{
  description = "flake-templates.nvim — devShell template manager for Neovim";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };

        nvim-test = pkgs.writeShellScriptBin "nvim-test" ''
          exec nvim --cmd "set rtp^=." -c "lua require('flake-templates').setup({})" "$@"
        '';

      in
      {
        packages.default = pkgs.vimUtils.buildVimPlugin {
          pname = "flake-templates-nvim";
          version = "0.1.0";
          src = ./.;
        };

        devShells.default = pkgs.mkShell {
          buildInputs = [
            nvim-test

            # Lua
            pkgs.lua-language-server
            pkgs.stylua
            pkgs.selene

            # Nix (templates are .nix files)
            pkgs.nil
            pkgs.alejandra

            # AI
            pkgs.claude-code
          ];

          shellHook = ''
            echo "flake-templates.nvim dev environment loaded"
            echo "  nvim-test  — launch neovim with plugin loaded"
          '';
        };
      }
    )
    // {
      overlays.default = final: prev: {
        vimPlugins = prev.vimPlugins // {
          flake-templates-nvim = self.packages.${prev.system}.default;
        };
      };
    };
}
