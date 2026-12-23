local utils = require("plugins.snacks_nvim.utils")
local show_hidden = utils.should_show_hidden(vim.fn.getcwd())

--- @type LazySpec
return {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    init = function()
        -- Get rid of keyboard LSP shortcuts I don't like
        pcall(vim.keymap.del, "n", "grn")
        pcall(vim.keymap.del, "n", "grx")
        pcall(vim.keymap.del, { "n", "x" }, "gra")
        pcall(vim.keymap.del, "n", "grr")
        pcall(vim.keymap.del, "n", "gri")
        pcall(vim.keymap.del, "n", "grt")
    end,
    keys = function() return require("plugins.snacks_nvim.keys") end,
    --- @type snacks.Config
    opts = {
        bigfile = { enabled = true },
        explorer = {
            enabled = true,
            replace_netrw = true,
            trash = true,
        },
        indent = { enabled = false }, -- indent-blankline draws indent guides
        input = { enabled = true },
        picker = {
            enabled = true,
            actions = {
                ["start_insert"] = function() vim.cmd("startinsert!") end,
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
                grep = utils.dropdown_input_conf,
                grep_buffers = utils.dropdown_input_conf,
                lines = utils.lines_config,

                lsp_declarations = utils.dropdown_conf,
                lsp_definitions = utils.dropdown_conf,
                lsp_implementations = utils.dropdown_conf,
                lsp_incoming_calls = utils.dropdown_conf,
                lsp_outgoing_calls = utils.dropdown_conf,
                lsp_references = utils.dropdown_conf,
                lsp_symbols = vim.tbl_deep_extend(
                    "force",
                    { filter = { ["lua"] = true } },
                    utils.dropdown_input_conf
                ),
                lsp_type_definitions = utils.dropdown_conf,
                lsp_workspace_symbols = utils.dropdown_input_conf,

                buffers = {
                    layout = utils.files_layout,
                    matcher = {
                        cwd_bonus = true,
                        frecency = true,
                        sort_empty = true,
                    },
                    formatters = {
                        file = {
                            filename_first = true,
                            truncate = "center",
                            min_width = 50,
                            filename_only = false,
                            icon_width = 2,
                            git_status_hl = false,
                        },
                    },
                    transform = "unique_file",
                    hidden = true,
                    ignored = true,
                    win = {
                        list = { keys = { ["P"] = "toggle_preview" } },
                        input = {
                            keys = {
                                ["P"] = { "toggle_preview", mode = { "n" } },
                            },
                        },
                    },
                },

                diagnostics = utils.dropdown_conf,
                diagnostics_buffer = utils.qf_config,

                git_hunks_buffer = utils.qf_config,
                git_hunks_open_buffers = utils.qf_config,
                git_log = { layout = { preset = "git_log" } },
                git_log_file = {
                    actions = {
                        ["show_diff"] = require("plugins.snacks_nvim.git").git_show_diff,
                    },
                    confirm = "show_diff",
                    layout = { preset = "git_log" },
                },
                git_status = { layout = { preset = "git_log" } },

                files = {
                    hidden = show_hidden,
                    ignored = true,
                },
                explorer = {
                    layout = utils.files_layout,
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
