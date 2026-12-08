--- @module "snacks.picker"

--- @class snacks.picker.git.Item: snacks.picker.Item
--- @field commit string the base commit hash for diff
--- @field target_ref? string optional target ref - "HEAD" if not specified

--- @type snacks.picker.layout.Config
local log_layout = {
    fullscreen = true,
    layout = {
        box = "horizontal",
        width = 0.8,
        min_width = 120,
        height = 0.8,
        border = true,
        {
            box = "vertical",
            border = false,
            title = "{title} {live} {flags}",
            { win = "input", height = 1, border = "bottom" },
            { win = "list", border = false },
        },
        { win = "preview", title = "{preview}", border = "left", width = 0.7 },
    },
}

--- @type fun(self: snacks.Picker, item?: snacks.picker.git.Item)
local function show_diff_action(self, item)
    if not self.closed then
        self:close()
    end

    if not item or not item.commit then
        vim.notify(
            "No item selected",
            vim.log.levels.WARN,
            { title = "Snacks picker" }
        )
        return
    end

    vim.cmd({
        cmd = "CodeDiff",
        args = { item.commit, item.target_ref },
    })
end

local function hunk_items(bufnrs)
    local gitsigns = require("gitsigns")
    local items = {}

    for _, bufnr in ipairs(bufnrs) do
        if vim.api.nvim_buf_is_loaded(bufnr) then
            local file = vim.api.nvim_buf_get_name(bufnr)
            local hunks = file ~= "" and gitsigns.get_hunks(bufnr) or nil

            for _, hunk in ipairs(hunks or {}) do
                local line = math.max(hunk.added.start, 1)
                items[#items + 1] = {
                    buf = bufnr,
                    file = file,
                    pos = { line, 0 },
                    text = file .. " " .. hunk.head,
                    comment = hunk.head,
                }
            end
        end
    end

    return items
end

local function show_hunks(source, items, title)
    Snacks.picker.pick({
        source = source,
        title = title,
        items = items,
        format = "file",
    })
end

local function git_hunks_buffer(bufnr)
    show_hunks(
        "git_hunks_buffer",
        hunk_items({ bufnr }),
        "Git Hunks: "
            .. vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")
    )
end

local function git_hunks_open_buffers()
    show_hunks(
        "git_hunks_open_buffers",
        hunk_items(vim.api.nvim_list_bufs()),
        "Git Hunks: Open Buffers"
    )
end

return {
    git_log_layout = log_layout,
    git_show_diff = show_diff_action,
    git_hunks_buffer = git_hunks_buffer,
    git_hunks_open_buffers = git_hunks_open_buffers,
}
