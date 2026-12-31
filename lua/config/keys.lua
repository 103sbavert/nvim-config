-- [[ Basic Keymaps ]]
-- Basic keymaps (built in vim actions, without any plugin dependency)

--- @type function(modes: string|string[], lhs: string, rhs: string|function, opts?: vim.keymap.set.Opts)
local map = function(mode, lhs, rhs, opts) vim.keymap.set(mode, lhs, rhs, opts) end

--- prevent misstypes 'q:' and 'q<macro>'
map("n", "q", "<Nop>")

-- Clear highlights on search when pressing <Esc> in normal mode
map("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- Toggle wrap
map(
    "n",
    "<leader>tw",
    function() vim.wo[0].wrap = not vim.wo[0].wrap end,
    { desc = "[w]rap" }
)

-- Toggle-open the terminal
map(
    { "n", "o", "t", "v" },
    "<C-/>",
    require("config.utils").toggle_term,
    { desc = "Open terminal" }
)

-- Sane gg and G behavior (operators keep the builtin linewise motions)
-- Move to the last character of the last line
map({ "n", "x" }, "G", function()
    local last_line = vim.api.nvim_buf_line_count(0)
    local last_col = #vim.api.nvim_buf_get_lines(0, -2, -1, false)[1] - 1
    vim.api.nvim_win_set_cursor(0, { last_line, math.max(0, last_col) })
end, { noremap = true })

-- Move to the first character of the first line
map(
    { "n", "x" },
    "gg",
    function() vim.api.nvim_win_set_cursor(0, { 1, 0 }) end,
    { noremap = true }
)

-- Custom character and line motion remaps
map({ "n", "o", "x" }, "=", "g_", { desc = "Last non-ws character" })
map({ "n", "o", "x" }, "-", "_", { desc = "First non-ws character" })
map({ "n", "o", "x" }, "_", "-", { desc = "Start of previous line" })
map({ "n", "o", "x" }, "g_", "=", { desc = "Indent (op)" })

-- Terminal kitty-keyboard-protocol fix (<C-@> -> <C-Space>)
map(
    { "n", "i", "v", "o", "c", "t", "l" },
    "<C-@>",
    "<C-Space>",
    { remap = true }
)

-- C-] as an alias for Esc
map(
    { "i", "n", "v", "o" },
    "<C-]>",
    "<Esc>",
    { desc = "Alias for <Esc>", remap = true, silent = true }
)

-- A mapped <Esc> executes the cmdline (`:help c_<Esc>`), <C-c> abandons it
map("c", "<C-]>", "<C-c>", { desc = "Abandon cmdline" })

-- C-] to exit term mode
-- Capslock can be mapped to <C-]> using keyd or a similar tool
map("t", "<C-]>", "<C-\\><C-n>", { desc = "Exit Term Mode", remap = true })

-- Key binds to navigate between tabs
map({ "n", "i", "v", "t" }, "<M-p>", function()
    if vim.fn.tabpagenr() > 1 then
        vim.cmd.tabprevious()
    else
        vim.notify("Already at first tab", vim.log.levels.WARN)
    end
end, { silent = true, desc = "[p]revious Tab" })

map({ "n", "i", "v", "t" }, "<M-n>", function()
    if vim.fn.tabpagenr() < vim.fn.tabpagenr("$") then
        vim.cmd.tabnext()
    else
        vim.notify("Already at last tab", vim.log.levels.WARN)
    end
end, { silent = true, desc = "[n]ext Tab" })

map({ "n", "i", "v", "t" }, "<M-o>", function()
    if vim.fn.tabpagewinnr(0, "$") > 1 then
        vim.cmd.wincmd("T")
    else
        vim.cmd.tabnew()
    end
end, { silent = true, desc = "[o]pen New Tab" })

map({ "n", "i", "v", "t" }, "<M-x>", function()
    if vim.fn.tabpagenr("$") ~= 1 then
        vim.cmd.tabclose()
    else
        vim.notify("Refusing to close only tab", vim.log.levels.WARN)
    end
end, { silent = true, desc = "E[x]it tab" })

--- @param win integer
--- @return boolean
local function is_float(win)
    return vim.api.nvim_win_get_config(win).relative ~= ""
end

map({ "n", "i", "v", "t" }, "<M-q>", function()
    -- Floating windows (notifications, popups) are not splits: closing the last
    -- split fails with E444 even while floats are open
    local splits = vim.tbl_filter(
        function(win) return not is_float(win) end,
        vim.api.nvim_tabpage_list_wins(0)
    )

    if is_float(0) or #splits > 1 then
        vim.cmd.close()
    else
        vim.notify("Refusing to close only window", vim.log.levels.WARN)
    end
end, { silent = true, desc = "[q]uit window" })

-- [[ Merged LazyVim Enhancements ]]

-- Better indenting (preserves visual selection)
map("x", "<", "<gv", { desc = "Outdent selection" })
map("x", ">", ">gv", { desc = "Indent selection" })

-- Move Lines
map(
    "n",
    "<M-j>",
    "<cmd>execute 'move .+' . v:count1<cr>==",
    { desc = "Move line down" }
)
map(
    "n",
    "<M-k>",
    "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==",
    { desc = "Move line up" }
)
map("i", "<M-j>", "<esc><cmd>m .+1<cr>==gi", { desc = "Move line down" })
map("i", "<M-k>", "<esc><cmd>m .-2<cr>==gi", { desc = "Move line up" })
map(
    "x",
    "<M-j>",
    ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv",
    { desc = "Move selection down" }
)
map(
    "x",
    "<M-k>",
    ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv",
    { desc = "Move selection up" }
)

-- Saner search direction (n always goes forward, N always goes backward)
map(
    "n",
    "n",
    "'Nn'[v:searchforward].'zv'",
    { expr = true, desc = "Next Match" }
)
map(
    { "x", "o" },
    "n",
    "'Nn'[v:searchforward]",
    { expr = true, desc = "Next Match" }
)
map(
    "n",
    "N",
    "'nN'[v:searchforward].'zv'",
    { expr = true, desc = "Prev Match" }
)
map(
    { "x", "o" },
    "N",
    "'nN'[v:searchforward]",
    { expr = true, desc = "Prev Match" }
)

-- Smart wrapped line movement (moves visual lines on wrap, logical lines on count)
map(
    { "n", "x" },
    "j",
    "v:count == 0 ? 'gj' : 'j'",
    { expr = true, silent = true, desc = "Down" }
)
map(
    { "n", "x" },
    "<Down>",
    "v:count == 0 ? 'gj' : 'j'",
    { expr = true, silent = true, desc = "Down" }
)
map(
    { "n", "x" },
    "k",
    "v:count == 0 ? 'gk' : 'k'",
    { expr = true, silent = true, desc = "Up" }
)
map(
    { "n", "x" },
    "<Up>",
    "v:count == 0 ? 'gk' : 'k'",
    { expr = true, silent = true, desc = "Up" }
)

-- Add undo break-points
map("i", ",", ",<c-g>u")
map("i", ".", ".<c-g>u")
map("i", ";", ";<c-g>u")
