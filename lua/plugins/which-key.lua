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
    event = "VeryLazy",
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
            width = math.floor(vim.go.columns * 0.30),
            height = { max = math.floor(vim.go.lines * 0.6) },
        },
        filter = function(mapping)
            return mapping.desc and vim.trim(mapping.desc) ~= "" -- exclude if no descripton is found
        end,
        spec = {
            { "<leader>", group = "Leader", mode = "n" },
            { "<Tab>", group = "T-leader", mode = "n" },

            -- `g` prefix groups
            -- { "gc", desc = "Comment", mode = "n" },

            { "0", desc = "Start of line", mode = { "n", "o", "v" } },
            { "$", desc = "End of line", mode = { "n", "o", "v" } },
            { "gq", desc = "Formatexpr (op)", mode = { "v", "n" } },
            { "gw", desc = "Text format (op)", mode = { "v", "n" } },
            { "gx", desc = "Open cursor path", mode = { "v", "n" } },

            { "[", group = "Backwards" },
            { "]", group = "Forwards" },

            -- `<leader>` prefix groups
            { "<leader>d", group = "[d]ebug", mode = { "n" } },
            { "<leader>g", group = "[g]it", mode = { "v", "n" } },
            { "<leader>b", group = "[b]reakpoints", mode = "n" },
            { "<leader>t", group = "[t]oggle", mode = { "n", "v" } },
            { "<leader>z", group = "Che[z]moi", mode = "n" },
            { "<leader>s", group = "[s]earch", mode = { "v", "n" } },
            { "<leader>l", group = "[l]SP", mode = { "v", "n" } },
            { "<leader>w", group = "[w]in & tabs", mode = { "n", "v" } },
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
                mode = { "n", "x" },
                silent = true,
            },
            {
                "<leader>ws",
                window_action(function() vim.cmd.split() end),
                desc = "Horizontal [s]plit",
                mode = { "n", "x" },
                silent = true,
            },
            {
                "<leader>we",
                window_action(function() vim.cmd.wincmd("=") end),
                desc = "[e]qualize splits",
                mode = { "n", "x" },
                silent = true,
            },

            {
                "<leader>wh",
                window_action("<C-h>"),
                desc = "Focus left",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wj",
                window_action("<C-j>"),
                desc = "Focus down",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wk",
                window_action("<C-k>"),
                desc = "Focus up",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wl",
                window_action("<C-l>"),
                desc = "Focus right",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },

            {
                "<leader>wH",
                window_action(
                    function() require("smart-splits").resize_left() end
                ),
                desc = "Resize left",
                mode = { "n", "x" },
                silent = true,
            },
            {
                "<leader>wJ",
                window_action(
                    function() require("smart-splits").resize_down() end
                ),
                desc = "Resize down",
                mode = { "n", "x" },
                silent = true,
            },
            {
                "<leader>wK",
                window_action(
                    function() require("smart-splits").resize_up() end
                ),
                desc = "Resize up",
                mode = { "n", "x" },
                silent = true,
            },
            {
                "<leader>wL",
                window_action(
                    function() require("smart-splits").resize_right() end
                ),
                desc = "Resize right",
                mode = { "n", "x" },
                silent = true,
            },

            {
                "<leader>wq",
                window_action("<M-q>"),
                desc = "Close window",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },

            { "<leader>wm", group = "[m]ove/swap pane", mode = { "n", "v" } },
            {
                "<leader>wmh",
                window_action("<M-S-h>"),
                desc = "Swap left",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wmj",
                window_action("<M-S-j>"),
                desc = "Swap down",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wmk",
                window_action("<M-S-k>"),
                desc = "Swap up",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },
            {
                "<leader>wml",
                window_action("<M-S-l>"),
                desc = "Swap right",
                mode = { "n", "x" },
                silent = true,
                expr = true,
                remap = true,
            },

            -- `<Tab>` prefix groups
            { "<Tab>g", group = "[g]it", mode = "n" },
        },
    },
}
