-- [[ Basic Keymaps ]]
-- Basic keymaps (built in vim actions, without any plugin dependency)

--- @type function(modes: string|string[], lhs: string, rhs: string|function, opts?: vim.keymap.set.Opts)
local map = function(mode, lhs, rhs, opts) vim.keymap.set(mode, lhs, rhs, opts) end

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

-- Sane gg and G behavior
-- Move to the last character of the last line
map({ "n", "o", "v" }, "G", function()
    local last_line = vim.api.nvim_buf_line_count(0)
    local last_col = #vim.api.nvim_buf_get_lines(0, -2, -1, false)[1] - 1
    vim.api.nvim_win_set_cursor(0, { last_line, math.max(0, last_col) })
end, { noremap = true })

-- Move to the first character of the first line
map(
    { "n", "o", "v" },
    "gg",
    function() vim.api.nvim_win_set_cursor(0, { 1, 0 }) end,
    { noremap = true }
)

-- Custom character and line motion remaps
-- map({ "n", "o", "v" }, "0", "0", { desc = "First character" }) -- Added in @which-key.lua since this is only a desc assignment
map({ "n", "o", "v" }, "=", "g_", { desc = "Last non-ws character" })
map({ "n", "o", "v" }, "-", "_", { desc = "First non-ws character" })
map({ "n", "o", "v" }, "$", "=", { desc = "Indent (op)" })
map({ "n", "o", "v" }, "_", "-", { desc = "Start of previous line" })
map({ "n", "o", "v" }, "g_", "$", { desc = "Last character" })

-- Terminal kitty-keyboard-protocol fix (<C-@> -> <C-Space>)
map(
    { "n", "i", "v", "o", "c", "t", "l" },
    "<C-@>",
    "<C-Space>",
    { remap = true }
)

-- Register custom file types handled by some plugins
vim.filetype.add({
    pattern = {
        [".*%.gitlab%-ci.*%.ya?ml"] = "yaml.gitlab",
        [".*%.tmpl"] = "gotmpl",
    },
})

-- C-] as an alias for Esc
map(
    { "i", "n", "c", "v", "o" },
    "<C-]>",
    "<Esc>",
    { desc = "Alias for <Esc>", remap = true, silent = true }
)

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
end, { silent = true, desc = "Previous Tab" })

map({ "n", "i", "v", "t" }, "<M-n>", function()
    if vim.fn.tabpagenr() < vim.fn.tabpagenr("$") then
        vim.cmd.tabnext()
    else
        vim.notify("Already at next tab", vim.log.levels.WARN)
    end
end, { silent = true, desc = "Next Tab" })

-- Move current buffer/window to a new tab
map({ "n", "i", "v", "t" }, "<M-o>", function()
    if vim.fn.tabpagenr("$") > 1 then
        vim.cmd.wincmd("T")
    else
        vim.cmd.tabnew()
    end
end, { silent = true, desc = "Open New Tab" })

-- Close current tab
map({ "n", "i", "v", "t" }, "<M-x>", function()
    if vim.fn.tabpagenr("$") ~= 1 then
        vim.cmd.tabclose()
    else
        vim.notify("Refusing to close only tab", vim.log.levels.WARN)
    end
end, { silent = true, desc = "Close Current Tab" })

map(
    { "n", "v" },
    "<leader>|",
    "<C-w>v",
    { silent = true, desc = "Split Vertically" }
)

map(
    { "n", "v" },
    "<leader>_",
    "<C-w>s",
    { silent = true, desc = "Split Horizontally" }
)

map(
    { "n", "v" },
    "<leader>=",
    "<C-w>=",
    { silent = true, desc = "Equalize All Splits" }
)

-- [[ Merged LazyVim Enhancements ]]

-- Better indenting (preserves visual selection)
map("v", "<", "<gv", { desc = "Outdent selection" })
map("v", ">", ">gv", { desc = "Indent selection" })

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
    "v",
    "<M-j>",
    ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv",
    { desc = "Move selection down" }
)
map(
    "v",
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
    { "v", "o" },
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
    { "v", "o" },
    "N",
    "'nN'[v:searchforward]",
    { expr = true, desc = "Prev Match" }
)

-- Smart wrapped line movement (moves visual lines on wrap, logical lines on count)
map(
    { "n", "v" },
    "j",
    "v:count == 0 ? 'gj' : 'j'",
    { expr = true, silent = true, desc = "Down" }
)
map(
    { "n", "v" },
    "<Down>",
    "v:count == 0 ? 'gj' : 'j'",
    { expr = true, silent = true, desc = "Down" }
)
map(
    { "n", "v" },
    "k",
    "v:count == 0 ? 'gk' : 'k'",
    { expr = true, silent = true, desc = "Up" }
)
map(
    { "n", "v" },
    "<Up>",
    "v:count == 0 ? 'gk' : 'k'",
    { expr = true, silent = true, desc = "Up" }
)

-- Add undo break-points
map("i", ",", ",<c-g>u")
map("i", ".", ".<c-g>u")
map("i", ";", ";<c-g>u")
