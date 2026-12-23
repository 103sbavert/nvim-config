--- @type LazySpec
return {
    "nvim-mini/mini.nvim",
    dependencies = {
        {
            "nvim-treesitter/nvim-treesitter-textobjects",
            init = function()
                -- Disable '[[/]]' mappings from runtime's go ftplugin
                --
                -- See: $VIMRUNTIME/ftplugin/go.vim
                vim.g.no_go_maps = 1
            end,
        },
    },
    config = function()
        require("plugins.mini_nvim.around_in")
        require("plugins.mini_nvim.statusline")

        -- Setup scans all global keymaps once per created mapping (~8 ms);
        -- keep it off the startup path
        vim.api.nvim_create_autocmd("User", {
            pattern = "VeryLazy",
            once = true,
            callback = function()
                require("mini.surround").setup({
                    mappings = {
                        add = "s", -- conflicts with builtin substitute; intended
                        find = "s/",
                        find_left = "s?",
                        update_n_lines = "sn", -- no default mapping; custom
                    },
                })
            end,
        })

        require("mini.comment").setup()

        if vim.g.have_nerd_font then
            require("mini.icons").setup()
        end
    end,
}
