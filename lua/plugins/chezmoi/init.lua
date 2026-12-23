local src_dir = vim.env.CHEZMOI_SOURCE_DIR
local src_files = src_dir and vim.fs.joinpath(src_dir, "*")

--- @type LazySpec
return {
    "103sbavert/nvim-chezmoi",
    branch = "main",
    dependencies = {
        "config.utils",
        "nvim-mini/mini.nvim",
        "nvim-lua/plenary.nvim",
        "folke/snacks.nvim",
        "j-hui/fidget.nvim",
    },
    enabled = function()
        if vim.fn.executable("chezmoi") == 0 then
            vim.notify(
                "Chezmoi is not on PATH, nvim-chezmoi plugin is disabled"
            )

            return false
        end

        return true
    end,
    main = "nvim-chezmoi",
    -- Without a known source dir, load only through keys/cmd (a `*` pattern
    -- would load on every file)
    event = src_files
            and { "BufReadPre " .. src_files, "BufNewFile " .. src_files }
        or nil,
    opts = {
        debug = false,
        source_path = src_dir,
        edit = {
            apply_on_save = "never",
        },
        execute_template = {
            open_in = "split",
        },
    },
    keys = function()
        local actions = require("plugins.chezmoi.actions")

        return {
            {
                "<leader>ze",
                actions.edit,
                desc = "[e]dit source file",
            },
            {
                "<leader>za",
                actions.apply,
                desc = "[a]pply to target",
            },
        }
    end,
    cmd = {
        "ChezmoiEdit",
        "ChezmoiApply",
        "ChezmoiManaged",
        "ChezmoiFiles",
        "ChezmoiDiff",
    },
    config = function(plugin, opts)
        --- @module "nvim-chezmoi"
        require(plugin.main).setup(opts)
        require("plugins.chezmoi.template")
        require("plugins.chezmoi.autocmd")
    end,
}
