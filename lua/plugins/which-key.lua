local wincmd = vim.cmd.wincmd

local show_w_menu = vim.schedule_wrap(
    function() require("which-key").show({ keys = "<leader>w" }) end
)

local function map_winmenu(lhs, rhs, desc, opts)
    local is_str = type(rhs) == "string"
    if not is_str and not vim.is_callable(rhs) then
        error(string.format("map_winmenu: Invalid rhs %s", rhs))
    end

    local mapping = opts or {}

    mapping[1] = lhs
    mapping[2] = function()
        show_w_menu()
        if is_str then
            return rhs
        end
        rhs()
    end
    mapping.desc = desc
    mapping.mode = mapping.mode or { "n", "x" }

    return mapping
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

            map_winmenu(
                "<leader>wp",
                "<M-p>",
                "[p]revious Tab",
                { mode = "n", expr = true, remap = true, silent = true }
            ),
            map_winmenu(
                "<leader>wn",
                "<M-n>",
                "[n]ext Tab",
                { mode = "n", expr = true, remap = true, silent = true }
            ),
            map_winmenu(
                "<leader>wo",
                "<M-o>",
                "[o]pen New Tab",
                { mode = "n", expr = true, remap = true, silent = true }
            ),
            map_winmenu(
                "<leader>wx",
                "<M-x>",
                "E[x]it tab",
                { mode = "n", expr = true, remap = true, silent = true }
            ),

            map_winmenu(
                "<leader>wv",
                function() wincmd("v") end,
                "Split [v]ertically",
                { silent = true }
            ),
            map_winmenu(
                "<leader>ws",
                function() wincmd("s") end,
                "Horizontal [s]plit",
                { silent = true }
            ),
            map_winmenu(
                "<leader>we",
                function() wincmd("=") end,
                "[e]qualize splits",
                { silent = true }
            ),

            map_winmenu(
                "<leader>wh",
                function() wincmd("h") end,
                "Focus left",
                { silent = true }
            ),
            map_winmenu(
                "<leader>wj",
                function() wincmd("j") end,
                "Focus down",
                { silent = true }
            ),
            map_winmenu(
                "<leader>wk",
                function() wincmd("k") end,
                "Focus up",
                { silent = true }
            ),
            map_winmenu(
                "<leader>wl",
                function() wincmd("l") end,
                "Focus right",
                { silent = true }
            ),

            map_winmenu(
                "<leader>wH",
                function() wincmd("H") end,
                "Resize left",
                { silent = true }
            ),
            map_winmenu(
                "<leader>wJ",
                function() wincmd("J") end,
                "Resize down",
                { silent = true }
            ),
            map_winmenu(
                "<leader>wK",
                function() wincmd("K") end,
                "Resize up",
                { silent = true }
            ),
            map_winmenu(
                "<leader>wL",
                function() wincmd("L") end,
                "Resize right",
                { silent = true }
            ),

            map_winmenu(
                "<leader>wq",
                "<M-q>",
                "Close window",
                { expr = true, remap = true, silent = true }
            ),

            { "<leader>wm", group = "[m]ove/swap pane", mode = { "n", "v" } },
            map_winmenu(
                "<leader>wmh",
                "<M-S-h>",
                "Swap left",
                { expr = true, remap = true, silent = true }
            ),
            map_winmenu(
                "<leader>wmj",
                "<M-S-j>",
                "Swap down",
                { expr = true, remap = true, silent = true }
            ),
            map_winmenu(
                "<leader>wmk",
                "<M-S-k>",
                "Swap up",
                { expr = true, remap = true, silent = true }
            ),
            map_winmenu(
                "<leader>wml",
                "<M-S-l>",
                "Swap right",
                { expr = true, remap = true, silent = true }
            ),

            -- `<Tab>` prefix groups
            { "<Tab>g", group = "[g]it", mode = "n" },
        },
    },
}
