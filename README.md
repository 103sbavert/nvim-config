# Neovim Config

Personal Neovim configuration focused on modularity and maintainability.
Originally based on [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim).

## At a Glance

- **Plugin manager:** [lazy.nvim](https://github.com/folke/lazy.nvim)
- **Bootstrap:** Neovim 0.12+'s [`vim.pack`](https://neovim.io/doc/user/pack/)
  installs lazy.nvim and bamboo.nvim
- **Theme:** [bamboo.nvim](https://github.com/ribru17/bamboo.nvim), `vulgaris`
  variant

## Requirements

- Neovim 0.13 or higher
- Required binaries: `git`, `make`, `unzip`, `rg`, `nvr`, `lazygit`
- Optional tools:
  - `typst` for `TypstCompile`
  - `pandoc` for `PandocCompile`
  - `typst` is also needed by `PandocCompile` when using its default PDF engine

## Installation

Clone the repository into your Neovim configuration directory, then start Neovim:

```bash
git clone https://github.com/103sbavert/nvim-config.git "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
nvim
```

## Directory Structure

```plain
nvim/
├── after/                         # Settings applied after Neovim defaults
│   ├── ftplugin/                  # Filetype-specific settings
│   │   └── <filetype>.lua
│   └── queries/                   # Treesitter query customizations
│       └── <language>/
│           └── <query>.scm
├── init.lua                       # Entry point for the configuration
├── lazy-lock.json                 # Versions of lazy.nvim plugins
├── nvim-pack-lock.json            # Versions of vim.pack packages
└── lua/
    ├── config/                    # Core settings, utilities, and health check
    │   ├── health.lua
    │   └── <config-module>.lua
    └── plugins/                   # lazy.nvim plugin specs and supporting code
        ├── <plugin-spec>.lua
        └── <feature>/             # Related specs and code grouped by feature
            ├── init.lua           # Optional feature entry point
            └── <support-module>.lua
```

The health check runs only when requested with `:checkhealth`. Plugin specs are
organized by plugin or feature, with reusable configuration kept in supporting
modules.
