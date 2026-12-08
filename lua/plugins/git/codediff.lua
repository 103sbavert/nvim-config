--- @type LazySpec
return {
    "esmuellert/codediff.nvim",
    cmd = {
        "CodeDiff",
    },
    dependencies = {
        "config.utils",
    },
    keys = {
        {
            "<leader>gD",
            function() vim.cmd("CodeDiff --cached") end,
            desc = "Staged [D]iff",
        },
        {
            "<leader>gd",
            function() vim.cmd("CodeDiff") end,
            desc = "Worktree [d]iff",
        },
    },
    opts = {
        diff = {
            layout = "side-by-side",
            cycle_next_hunk = true,
            cycle_next_file = true,
            jump_to_first_change = true,
        },
        explorer = {
            position = "left",
            width = 40,
            auto_refresh = true,
        },
        keymaps = {
            view = {
                toggle_stage = false,
            },
        },
    },
}
