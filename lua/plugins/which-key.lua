local function window_action(rhs)
    return function()
        if vim.is_callable(rhs) then
            rhs()
        end

        vim.schedule(
            function() require("which-key").show({ keys = "<leader>w" }) end
        )

        if type(rhs) == "string" then
            return rhs
        end
    end
end

--- @type LazySpec
return {
    "folke/which-key.nvim",
    --- @module "which-key"
    --- @type wk.Opts
    opts = {
        delay = 300,
        preset = "helix",
        plugins = {
            marks = true,
            registers = true,
            spelling = { enabled = true },
            presets = {
                operators = true,
                motions = true,
                text_objects = true,
                windows = true,
                nav = true,
                z = true,
                g = true,
            },
        },
        icons = { mappings = false },
        win = {
            width = math.floor(vim.o.columns * 0.30),
            height = { max = math.floor(vim.o.lines * 0.6) },
        },
        filter = function(mapping)
            return mapping.desc and vim.trim(mapping.desc) ~= "" -- exclude if no descripton is found
        end,
        spec = {
            { "<leader>", group = "First leader", mode = "n" },
            { "\\", group = "Second leader", mode = "n" },

            -- `g` prefix groups
            -- { "gc", desc = "Comment", mode = "n" },

            { "0", desc = "Format (smart)", mode = { "n", "o", "v" } },
            { "$", desc = "End of line", mode = { "n", "o", "v" } },
            { "gq", desc = "Format (smart)", mode = { "v", "n" } },
            { "gw", desc = "Format (dumb)", mode = { "v", "n" } },
            { "gx", desc = "Open URI/path under cusor", mode = { "v", "n" } },

            { "[", group = "Backwards" },
            { "]", group = "Forwards" },

            -- `<leader>` prefix groups
            { "<leader>d", group = "[d]ebug", mode = { "n" } },
            { "<leader>g", group = "[g]it", mode = { "v", "n" } },
            { "<leader>b", group = "[b]reakpoints", mode = "n" },
            { "<leader>t", group = "[t]oggle", mode = "n" },
            { "<leader>z", group = "Che[z]moi", mode = "n" },
            { "<leader>p", group = "[p]ickers", mode = { "v", "n" } },
            { "<leader>/", group = "Grep", mode = { "v", "n" } },
            { "<leader>l", group = "[l]SP", mode = { "v", "n" } },
            { "<leader>w", group = "[w]indows and tabs", mode = { "n", "v" } },
            {
                "<leader>wp",
                window_action("<M-p>"),
                desc = "[p]revious Tab",
                mode = "n",
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wn",
                window_action("<M-n>"),
                desc = "[n]ext Tab",
                mode = "n",
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wo",
                window_action("<M-o>"),
                desc = "[o]pen New Tab",
                mode = "n",
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wx",
                window_action("<M-x>"),
                desc = "E[x]it tab",
                mode = "n",
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wv",
                window_action(function() vim.cmd.vsplit() end),
                desc = "Split [v]ertically",
                mode = { "n", "v" },
                silent = true,
            },
            {
                "<leader>ws",
                window_action(function() vim.cmd.split() end),
                desc = "Horizontal [s]plit",
                mode = { "n", "v" },
                silent = true,
            },
            {
                "<leader>we",
                window_action(function() vim.cmd.wincmd("=") end),
                desc = "[e]qualize splits",
                mode = { "n", "v" },
                silent = true,
            },

            -- `\` prefix groups
            { "\\g", group = "[g]it", mode = "n" },
        },
    },
}
