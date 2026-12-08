local show_hidden =
    require("plugins.snacks_nvim.utils").should_show_hidden(vim.fn.getcwd())

local function list_picker_config()
    return {
        layout = "ivy_split",
        jump = { close = false },
        auto_close = false,
        focus = "list",
        win = {
            input = { minimal = true },
            list = { minimal = true },
        },
    }
end

--- @type LazySpec
return {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    keys = function()
        -- Get rid of keyboard LSP shortcuts I don't like
        vim.keymap.del("n", "grn")
        vim.keymap.del("n", "grx")
        vim.keymap.del({ "n", "x" }, "gra")
        vim.keymap.del("n", "grr")
        vim.keymap.del("n", "gri")
        vim.keymap.del("n", "grt")

        return require("plugins.snacks_nvim.keys")
    end,
    --- @type snacks.Config
    opts = {
        bigfile = { enabled = true },
        explorer = {
            enabled = true,
            replace_netrw = true,
            trash = true,
        },
        indent = { enabled = true },
        input = { enabled = true },
        picker = {
            enabled = true,
            actions = {
                ["start_insert"] = function() vim.cmd("startinsert!") end,
                ["show_diff"] = require("plugins.snacks_nvim.git").git_show_diff,
            },
            win = {
                input = {
                    keys = {
                        ["/"] = {
                            "start_insert",
                            mode = { "n" },
                            desc = "Start insert",
                        },
                        ["<ESC>"] = {
                            "focus_list",
                            mode = { "i", "n" },
                            desc = "Focus list",
                        },
                    },
                },
                list = {
                    keys = {
                        ["/"] = {
                            "focus_input",
                            mode = { "n" },
                            desc = "Focus input",
                        },
                        ["<ESC>"] = {
                            "close",
                            mode = { "n", "i" },
                            desc = "Close picker",
                        },
                    },
                },
            },
            layouts = {
                ["git_log"] = require("plugins.snacks_nvim.git").git_log_layout,
            },
            sources = {
                buffers = {
                    matcher = {
                        cwd_bonus = true,
                        frecency = true,
                        sort_empty = true,
                    },
                    transform = "unique_file",
                    hidden = true,
                    ignored = true,
                },
                diagnostics_buffer = list_picker_config(),
                git_hunks_buffer = list_picker_config(),
                git_hunks_open_buffers = list_picker_config(),
                git_status = {
                    layout = {
                        preset = "git_log",
                    },
                },
                git_log_file = {
                    confirm = "show_diff",
                    layout = {
                        preset = "git_log",
                    },
                },
                git_log = {
                    layout = {
                        preset = "git_log",
                    },
                },
                files = {
                    hidden = show_hidden,
                    ignored = true,
                },
                lsp_symbols = {
                    filter = {
                        ["lua"] = true,
                    },
                },
                explorer = {
                    layout = {
                        layout = {
                            box = "horizontal",
                            position = "float",
                            row = 1,
                            col = vim.o.columns - 2,
                            width = vim.o.columns - 2,
                            height = vim.o.lines - 2,
                            border = "none",
                            hidden = { "preview" },
                            backdrop = false,
                            {
                                win = "preview",
                                title = "{preview}",
                                border = "rounded",
                            },
                            {
                                box = "vertical",
                                width = 40,
                                {
                                    win = "input",
                                    height = 1,
                                    title = "{title} {live} {flags}",
                                    border = "rounded",
                                    title_pos = "center",
                                },
                                {
                                    win = "list",
                                    border = "rounded",
                                },
                            },
                        },
                    },
                    auto_close = true,
                    hidden = show_hidden,
                    sort = { fields = { "#text:inc" } },
                    focus = "input",
                    actions = {
                        ["explorer_change_dir"] = function(e)
                            vim.api.nvim_set_current_dir(e:dir())
                        end,
                    },
                    win = {
                        list = {
                            keys = {
                                ["]c"] = "explorer_git_next",
                                ["]g"] = false,
                                ["[c"] = "explorer_git_prev",
                                ["[g"] = false,
                                ["."] = "explorer_change_dir",
                            },
                        },
                    },
                },
            },
        },
        notify = {
            enabled = true,
        },
        notifier = {
            enabled = true,
            style = "compact",
        },
        quickfile = { enabled = true },
        scope = { enabled = true },
        scroll = { enabled = true },
        styles = {
            notification = {
                border = "rounded",
            },
        },
    },
    config = function(_, opts)
        require("snacks").setup(opts)

        -- INFO: Patch `snacks.picker.source.lsp.request` to display a spinner
        -- notification while awaiting the LSP response.
        local lsp_source = require("snacks.picker.source.lsp")

        ---@diagnostic disable-next-line: duplicate-set-field
        lsp_source.request =
            require("plugins.snacks_nvim.utils").custom_lsp_request(
                lsp_source.request
            )

        -- INFO: Override the explorer finder so tree view is only used while the
        -- filter is empty (full paths while searching).
        local explorer_source = require("snacks.picker.source.explorer")
        explorer_source.explorer =
            require("plugins.snacks_nvim.utils").explorer_tree_finder(
                explorer_source.explorer
            )

        require("plugins.snacks_nvim.autocmds")
    end,
}
