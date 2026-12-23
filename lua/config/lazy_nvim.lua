vim.pack.add({ gh("folke/lazy.nvim") })

local su_skip = {
    ["codediff.nvim"] = true,
    ["easy-dotnet.nvim"] = true,
    ["gitsigns.nvim"] = true,
    ["lazygit.nvim"] = true,
    ["leetcode.nvim"] = true,
    ["live-preview.nvim"] = true,
    ["mason-lspconfig.nvim"] = true,
    ["mason-nvim-dap.nvim"] = true,
    ["mason-tool-installer.nvim"] = true,
    ["mason.nvim"] = true,
    ["mdnotes.nvim"] = true,
    ["neogit"] = true,
    ["nvim-chezmoi"] = true,
    ["nvim-dap"] = true,
    ["nvim-dap-view"] = true,
    ["nvim-dap-virtual-text"] = true,
    ["obsidian.nvim"] = true,
    ["typst-preview.nvim"] = true,
}

--- @param self LazyPlugin
--- @return boolean
local function default_cond(self)
    if not vim.g.su_session then
        return true
    end
    return not su_skip[self.name]
end

local small_plugins = {
    { "windwp/nvim-autopairs", event = "InsertEnter", config = true },
    {
        "lukas-reineke/indent-blankline.nvim",
        main = "ibl",
        event = { "BufReadPost", "BufNewFile" },
        config = true,
    },
    {
        "NMAC427/guess-indent.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            auto_cmd = true,
            --- @type vim.bo
            on_tab_options = {
                expandtab = true,
                softtabstop = -1,
            },
            --- @type vim.bo
            on_space_options = {
                expandtab = true,
                tabstop = "detected",
                softtabstop = "detected",
                shiftwidth = "detected",
            },
        },
    },
    {
        "sphamba/smear-cursor.nvim",
        event = "VeryLazy",
        --- @module 'smear_cursor.config'
        --- @type SmearCursor.Config
        opts = {
            matrix_pixel_threshold = 0.7,
            smear_between_neighbor_lines = false,

            damping = 1.0,
            distance_stop_animating = 0.8,
            stiffness = 0.6,
            trailing_stiffness = 0.6,

            damping_insert_mode = 1.0,
            distance_stop_animating_vertical_bar = 0.3,
            stiffness_insert_mode = 0.8,
            trailing_stiffness_insert_mode = 0.8,
        },
        config = true,
    },
    {
        --- @module "tiny-inline-diagnostic"
        "rachartier/tiny-inline-diagnostic.nvim",
        event = "LspAttach",
        --- @type PluginConfig
        opts = {
            preset = "modern",
            options = {
                throttle = 500,
                add_messages = {
                    display_count = true,
                },
            },
        },
        config = true,
    },
    {
        "folke/todo-comments.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        event = { "BufReadPost", "BufNewFile" },
        cmd = { "TodoQuickFix", "TodoLocList" },
        config = true,
    },
    {
        "j-hui/fidget.nvim",
        lazy = true,
        opts = {
            progress = {
                ignore_done_already = true,
                ignore_empty_message = true,
                display = {
                    render_limit = 3,
                    done_ttl = 1,
                },
            },
        },
        config = true,
    },
}

local pseudo_plugins = {
    {
        name = "config.utils",
        main = "config.utils",
        dir = vim.fn.stdpath("config"),
        lazy = true,
        dependencies = "j-hui/fidget.nvim",
    },
}

-- lazy.nvim resets 'runtimepath' on setup, dropping plugins already loaded by
-- vim.pack (e.g. the colorscheme); lazy.nvim re-adds itself
local vim_pack_paths = vim.iter(vim.pack.get(nil, { info = false }))
    :filter(function(p) return p.active and p.spec.name ~= "lazy.nvim" end)
    :map(function(p) return p.path end)
    :totable()

require("lazy").setup({
    --- @type LazySpec[]
    spec = {
        { import = "plugins" },
        pseudo_plugins,
        small_plugins,
    },
    defaults = {
        cond = default_cond,
        lazy = false,
    },
    performance = {
        rtp = {
            paths = vim_pack_paths,
            -- netrw: replaced by snacks explorer; rplugin: no remote plugins
            disabled_plugins = { "netrwPlugin", "rplugin", "tohtml", "tutor" },
        },
    },
})
