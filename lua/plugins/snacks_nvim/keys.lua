local utils = require("plugins.snacks_nvim.utils")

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
        "go",
        function() Snacks.picker.buffers() end,
        desc = "[o]pen buffers",
    },
    -- Grep pickers
    {
        "<leader>so",
        function() Snacks.picker.grep_buffers() end,
        desc = "[o]pen buffers",
    },
    {
        "<leader>sw",
        function() Snacks.picker.grep() end,
        desc = "[w]orkspace",
    },
    {
        "g/",
        function() Snacks.picker.lines() end,
        desc = "Current Buffer",
    },
    {
        "gs",
        utils.grep_operator,
        expr = true,
        desc = "[s]earch (op)",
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
        function() Snacks.picker.lsp_definitions() end,
        desc = "[g]oto [d]efinition",
    },
    {
        "gD",
        function() Snacks.picker.lsp_declarations() end,
        desc = "[g]oto [D]eclaration",
    },
    {
        "gr",
        function() Snacks.picker.lsp_references() end,
        nowait = true,
        desc = "[g]oto [r]eferences",
    },
    {
        "gI",
        function() Snacks.picker.lsp_implementations() end,
        desc = "[g]oto [I]mplementation",
    },
    {
        "gy",
        function() Snacks.picker.lsp_type_definitions() end,
        desc = "[g]oto t[y]pe Definition",
    },
    -- <leader>l LSP group
    {
        "<leader>ls",
        function() Snacks.picker.lsp_symbols() end,
        desc = "[s]ymbols: buffer",
    },
    {
        "<leader>lS",
        function() Snacks.picker.lsp_workspace_symbols() end,
        desc = "[S]ymbols: workspace",
    },
    {
        "<leader>lc",
        function() Snacks.picker.lsp_incoming_calls() end,
        desc = "In[c]oming calls",
    },
    {
        "<leader>ld",
        function() Snacks.picker.diagnostics() end,
        desc = "Workspace [d]iagnostics",
    },
    {
        "<leader>lg",
        function() Snacks.picker.lsp_outgoing_calls() end,
        desc = "Out[g]oing calls",
    },
    -- General Pickers
    {
        "<leader>.",
        function() Snacks.picker.resume() end,
        desc = "[.] Last picker",
    },
    {
        "<Tab>p",
        function() Snacks.picker.pickers() end,
        desc = "[p]ickers",
    },
    {
        "<Tab>c",
        function()
            Snacks.picker.files({
                cwd = vim.fn.stdpath("config"),
                follow = true,
            })
        end,
        desc = "[c]onfig Files",
    },
    {
        "<Tab>h",
        function() Snacks.picker.help() end,
        desc = "[h]elp Tags",
    },
    {
        "<Tab>j",
        function() Snacks.picker.jumps() end,
        desc = "[j]ump",
    },
    {
        "<Tab>k",
        function() Snacks.picker.keymaps() end,
        desc = "[k]eymaps",
    },
    {
        "<Tab>m",
        function() Snacks.picker.commands() end,
        desc = "User Co[m]mands",
    },
}
