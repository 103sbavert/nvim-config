local utils = require("plugins.snacks_nvim.utils")
local dropdown_conf = utils.dropdown_conf
local dropdown_input_conf = utils.dropdown_input_conf

--- @module "snacks"
--- @type LazyKeysSpec[]
return {
    -- File explorer
    {
        "<leader><leader>",
        function()
            local explorer = Snacks.picker.get({ source = "explorer" })[1]

            if not explorer then
                Snacks.explorer()
            ---@diagnostic disable-next-line: undefined-field
            elseif explorer:is_focused() then
                vim.cmd.wincmd("p")
            else
                ---@diagnostic disable-next-line: undefined-field
                explorer:focus()
            end
        end,
        desc = "Toggle Explorer",
    },
    {
        "\\\\",
        function() Snacks.picker.buffers() end,
        desc = "Open buffers",
    },
    -- Grep pickers
    {
        "go",
        function() Snacks.picker.grep_buffers(dropdown_input_conf) end,
        desc = "Grep: [o]pen buffers",
    },
    {
        "gW",
        function() Snacks.picker.grep(dropdown_input_conf) end,
        desc = "Grep: [W]orkspace",
    },
    {
        "gb",
        function() Snacks.picker.lines() end,
        desc = "Grep: [b]uffer",
    },
    {
        "gs",
        utils.grep_operator,
        expr = true,
        desc = "Grep: [s]earch (op)",
        mode = { "n", "x" },
    },
    {
        "<leader>q",
        function() Snacks.picker.diagnostics_buffer() end,
        desc = "diagnostics [q]uickfix",
    },
    -- LSP jump bindings
    {
        "gd",
        function() Snacks.picker.lsp_definitions(dropdown_conf) end,
        desc = "[g]oto [d]efinition",
    },
    {
        "gD",
        function() Snacks.picker.lsp_declarations(dropdown_conf) end,
        desc = "[g]oto [D]eclaration",
    },
    {
        "gr",
        function() Snacks.picker.lsp_references(dropdown_conf) end,
        nowait = true,
        desc = "[g]oto [r]eferences",
    },
    {
        "gI",
        function() Snacks.picker.lsp_implementations(dropdown_conf) end,
        desc = "[g]oto [I]mplementation",
    },
    {
        "gy",
        function() Snacks.picker.lsp_type_definitions(dropdown_conf) end,
        desc = "[g]oto t[y]pe Definition",
    },
    -- <leader>l LSP group
    {
        "<leader>ls",
        function() Snacks.picker.lsp_symbols(dropdown_input_conf) end,
        desc = "[s]ymbols: buffer",
    },
    {
        "<leader>lS",
        function() Snacks.picker.lsp_workspace_symbols(dropdown_input_conf) end,
        desc = "[S]ymbols: workspace",
    },
    {
        "<leader>lc",
        function() Snacks.picker.lsp_incoming_calls(dropdown_conf) end,
        desc = "In[c]oming Calls",
    },
    {
        "<leader>ld",
        function() Snacks.picker.diagnostics(dropdown_conf) end,
        desc = "workspace [d]iagnostics",
    },
    {
        "<leader>lg",
        function() Snacks.picker.lsp_outgoing_calls(dropdown_conf) end,
        desc = "Out[g]oing Calls",
    },
    -- <leader>p group pickers
    {
        "\\p",
        function() Snacks.picker.pickers() end,
        desc = "[p]ickers",
    },
    {
        "<leader>pc",
        function()
            Snacks.picker.files({
                cwd = vim.fn.stdpath("config"),
                follow = true,
            })
        end,
        desc = "[c]onfig Files",
    },
    {
        "\\h",
        function() Snacks.picker.help() end,
        desc = "[h]elp Tags",
    },
    {
        "\\k",
        function() Snacks.picker.keymaps() end,
        desc = "[k]eymaps",
    },
    {
        "\\m",
        function() Snacks.picker.commands() end,
        desc = "User Co[m]mands",
    },
    {
        "g.",
        function() Snacks.picker.resume() end,
        desc = "[.] Last Picker",
    },
    --- Git pickers
    {
        "<leader>gt",
        function() Snacks.picker.git_status() end,
        desc = "s[t]atus",
    },
    {
        "\\gq",
        function() require("plugins.snacks_nvim.git").git_hunks_open_buffers() end,
        desc = "hunk [q]uickfix: open buffers",
    },
    {
        "\\go",
        function() Snacks.picker.git_log() end,
        desc = "l[o]g",
    },
    {
        "\\gd",
        function() Snacks.picker.git_log_file() end,
        desc = "[d]iff file",
    },
}
