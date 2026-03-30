# flake-templates.nvim

| ![](docs/vanilla_nvim_menu.png) | ![](docs/fancy_nvim_menu.png) |
| ------------------------------- | ----------------------------- |

A Neovim plugin for managing Nix devShell flake templates. Ships with templates for common languages (Rust, Python, C/C++, Java, Node, Julia, Jupyter) and a minimal skeleton browsable via a floating menu with syntax-highlighted previews. User templates are stored separately, and bundled ones can be forked into user space for editing.

## Installation

### lazy.nvim

```lua
{
  "user/flake-templates.nvim",
  cmd = { "FlakeTemplate", "FlakeTemplateNew", "FlakeTemplateEdit", "FlakeTemplateSave", "FlakeTemplateDelete" },
  opts = {},
}
```

### Nix flake overlay

Add the flake as an input and apply the overlay:

```nix
{
  inputs.flake-templates-nvim.url = "github:your-user/flake-templates.nvim";

  outputs = { self, nixpkgs, flake-templates-nvim, ... }:
  let
    pkgs = import nixpkgs {
      system = "x86_64-linux";
      overlays = [ flake-templates-nvim.overlays.default ];
    };
  in {
  };
}
```

Then add `pkgs.vimPlugins.flake-templates-nvim` to your Neovim plugin list (whether through nixvim, home-manager, or a wrapper).

## Setup

```lua
require("flake-templates").setup({
  -- where user templates and metadata.json are stored
  user_templates_path = "~/.config/flake-templates",

  -- open the generated flake.nix in a buffer after applying
  open_after_apply = true,

  -- carousel layout tuning
  carousel = {
    min_card_width = 30,  -- below this, reduce visible card count
    max_visible = 3,      -- upper bound on simultaneous cards
  },
})
```

All options shown are defaults. Calling `setup({})` with no overrides works fine.

## Commands

| Command                | Action                                                                                     |
| ---------------------- | ------------------------------------------------------------------------------------------ |
| `:FlakeTemplate`       | Open the carousel browser. Select a template, then pick an action (Apply, Edit, Delete).   |
| `:FlakeTemplateNew`    | Create a new user template (prompts for name, description, language, then opens a buffer). |
| `:FlakeTemplateEdit`   | Open the carousel in edit mode. Selecting a bundled template forks it to user space first. |
| `:FlakeTemplateSave`   | Save the current directory's flake as a reusable user template.                            |
| `:FlakeTemplateDelete` | Delete a user template (bundled templates can't be deleted).                               |

## Bundled templates

Each template is a flake with a devShell configured for its language:

- **rust** - rust-overlay, rust-analyzer, rust-src
- **python** - nix-managed packages, pyright, ruff
- **python-uv** - uv for pyproject.toml-based workflows
- **c-cpp** - gcc, valgrind, clangd
- **java** - JDK 21, maven, jdt-language-server
- **node** - typescript-language-server, prettier
- **julia** - julia-bin, auto thread count
- **jupyter** - Python kernel, pyright, common data science packages
- **minimal** - empty devShell placeholder

User templates override bundled ones by name.

## User templates

User templates are at `user_templates_path` (default `~/.config/flake-templates/`), with template files in a `templates/` subdirectory.
