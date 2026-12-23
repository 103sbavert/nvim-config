--- @type LazySpec
return {
    "lewis6991/gitsigns.nvim",
    dependencies = {
        "folke/snacks.nvim",
        "NeogitOrg/neogit",
        "esmuellert/codediff.nvim",
    },
    event = { "VeryLazy" },
    --- @type Gitsigns.Config
    opts = {
        diff_opts = {
            linematch = 100,
            algorithm = "histogram",
        },
        signs = {
            add = { text = "┆" },
            change = { text = "┆" },
            changedelete = { text = "¦̶" },
            delete = { text = "┄" },
            topdelete = { text = "﹉" },
            untracked = { text = "⋮" },
        },
        signs_staged = {
            add = { text = "┃" },
            change = { text = "┃" },
            changedelete = { text = "┣" },
            delete = { text = "━" },
            topdelete = { text = "▔" },
        },
        attach_to_untracked = true,
        current_line_blame_opts = {
            delay = 200,
            ignore_whitespace = true,
        },
        on_attach = function(bufnr)
            local gitsigns = require("gitsigns")
            local utils = require("plugins.git.utils")

            --- Buffer-local git keymap under "<leader>g".
            --- @param keys string Key suffix appended to "<leader>g".
            --- @param rhs string|fun() Right-hand side of the mapping.
            --- @param desc string Keymap description.
            --- @param modes string|string[]? Defaults to "n".
            local function map_git(keys, rhs, desc, modes)
                vim.keymap.set(modes or "n", "<leader>g" .. keys, rhs, {
                    buffer = bufnr,
                    desc = desc,
                })
            end

            -- Navigation
            do
                vim.keymap.set(
                    { "n", "x" },
                    "]c",
                    utils.nav_hunk("next"),
                    { buffer = bufnr, expr = true, desc = "Next hunk" }
                )

                vim.keymap.set(
                    { "n", "x" },
                    "[c",
                    utils.nav_hunk("prev"),
                    { buffer = bufnr, expr = true, desc = "Previous hunk" }
                )
            end

            -- Staging
            do
                local function visual_hunk_stage()
                    local s, e = vim.fn.line("."), vim.fn.line("v")
                    if s > e then
                        s, e = e, s
                    end
                    local range = { s, e }
                    local locbufnr = vim.api.nvim_get_current_buf()
                    if not utils.ask_save_stage(locbufnr) then
                        return
                    end

                    gitsigns.stage_hunk(range, { greedy = false })
                end

                local function normal_hunk_stage()
                    local locbufnr = vim.api.nvim_get_current_buf()
                    if not utils.ask_save_stage(locbufnr) then
                        return
                    end

                    gitsigns.stage_hunk()
                end

                -- hunk
                if type(_G.map_toggle_key) == "function" then
                    _G.map_toggle_key(
                        "s",
                        normal_hunk_stage,
                        "[s]tage hunk",
                        { "n" },
                        { buffer = bufnr }
                    )

                    _G.map_toggle_key(
                        "s",
                        visual_hunk_stage,
                        "[s]tage hunk",
                        { "x" },
                        { buffer = bufnr }
                    )
                end

                map_git("s", function()
                    local locbufnr = vim.api.nvim_get_current_buf()
                    if not utils.ask_save_stage(locbufnr) then
                        return
                    end

                    gitsigns.stage_buffer()
                end, "[s]tage buffer")

                map_git("u", function()
                    local locbufnr = vim.api.nvim_get_current_buf()
                    if not utils.ask_save_stage(locbufnr) then
                        return
                    end

                    gitsigns.reset_buffer_index()
                end, "[u]nstage buffer")
            end

            -- History
            do
                map_git(
                    "b",
                    function() gitsigns.blame({ ignore_whitespace = false }) end,
                    "[b]lame buffer"
                )

                vim.keymap.set(
                    "n",
                    "<Tab>gb",
                    function() gitsigns.blame_line({ full = true }) end,
                    {
                        buffer = bufnr,
                        desc = "line [b]lame popup",
                    }
                )

                vim.keymap.set("n", "<Tab>gp", gitsigns.preview_hunk, {
                    buffer = bufnr,
                    desc = "[p]review hunk",
                })
            end

            map_git(
                "q",
                function()
                    require("plugins.snacks_nvim.git").git_hunks_buffer(bufnr)
                end,
                "[q]uickfix: buffer hunks"
            )

            -- Resets
            do
                map_git("r", function()
                    local locbufnr = vim.api.nvim_get_current_buf()
                    utils.ask_reset_save(
                        locbufnr,
                        function(done) gitsigns.reset_hunk(nil, nil, done) end
                    )
                end, "[r]eset cursor hunk")

                map_git("R", function()
                    local locbufnr = vim.api.nvim_get_current_buf()
                    utils.ask_reset_save(locbufnr, function(done)
                        gitsigns.reset_buffer()
                        done()
                    end)
                end, "[R]eset buffer")

                map_git("r", function()
                    local s, e = vim.fn.line("."), vim.fn.line("v")
                    if s > e then
                        s, e = e, s
                    end
                    local range = { s, e }
                    local locbufnr = vim.api.nvim_get_current_buf()
                    utils.ask_reset_save(
                        locbufnr,
                        function(done)
                            gitsigns.reset_hunk(range, { greedy = false }, done)
                        end
                    )
                end, "[r]eset selection", "x")
            end

            -- Text object
            do
                vim.keymap.set(
                    { "o", "x" },
                    "ac",
                    function() utils.select_hunk(true) end,
                    { buffer = bufnr, desc = "git [c]hange" }
                )

                vim.keymap.set(
                    { "o", "x" },
                    "ic",
                    function() utils.select_hunk(false) end,
                    { buffer = bufnr, desc = "git [c]hange" }
                )
            end

            --- @module "snacks"
            -- External mappings
            do
                vim.keymap.set(
                    "n",
                    "<leader>gd",
                    function() vim.cmd("CodeDiff") end,
                    {
                        buffer = bufnr,
                        desc = "[d]iff: all",
                    }
                )

                vim.keymap.set(
                    "n",
                    "<leader>gD",
                    function() vim.cmd("CodeDiff --cached") end,
                    {
                        buffer = bufnr,
                        desc = "[D]iff: staged",
                    }
                )

                vim.keymap.set(
                    "n",
                    "<Tab>gs",
                    function() Snacks.picker.git_status() end,
                    {
                        buffer = bufnr,
                        desc = "[s]tatus",
                    }
                )

                vim.keymap.set(
                    "n",
                    "<Tab>gl",
                    function() Snacks.picker.git_log() end,
                    {
                        buffer = bufnr,
                        desc = "[l]og",
                    }
                )

                vim.keymap.set(
                    "n",
                    "<Tab>gq",
                    function()
                        require("plugins.snacks_nvim.git").git_hunks_open_buffers()
                    end,
                    { buffer = bufnr, desc = "hunk [q]uickfix: open buffers" }
                )

                vim.keymap.set(
                    "n",
                    "<Tab>gd",
                    function() Snacks.picker.git_log_file() end,
                    {
                        buffer = bufnr,
                        desc = "[d]iff file history",
                    }
                )
            end

            -- Toggles
            do
                if type(_G.map_toggle_key) == "function" then
                    _G.map_toggle_key(
                        "b",
                        gitsigns.toggle_current_line_blame,
                        "line [b]lame hint",
                        "n",
                        { buffer = bufnr }
                    )
                end
            end
        end,
    },
}
