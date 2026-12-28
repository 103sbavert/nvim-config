local NS = vim.api.nvim_create_namespace("jump")
local LABELS = "abcdefghijklmnopqrstuvwxyz"
local N = #LABELS

vim.api.nvim_set_hl(0, "JumpLabel", { link = "CurSearch", default = true })

local function find_matches(buf, pat)
    local cur = vim.api.nvim_win_get_cursor(0)
    local cur_row = cur[1] - 1
    local top, bot = vim.fn.line("w0"), vim.fn.line("w$")

    ---@type { lnum: integer, byteidx: integer, text: string }[]
    local found = vim.fn.matchbufline(buf, pat, top, bot)

    local lines = vim.api.nvim_buf_get_lines(buf, top - 1, bot, false)
    local cur_line = lines[cur[1] - top + 1] or ""
    -- Character columns: utf-32 units (utf-8 units are bytes)
    local cur_ccol = vim.str_utfindex(cur_line, "utf-32", cur[2], false)

    local check_folds = vim.wo.foldenable
    local fold_cache = {}

    local items = {}
    for _, m in ipairs(found) do
        local lnum = m.lnum
        local hidden = false
        if check_folds then
            hidden = fold_cache[lnum]
            if hidden == nil then
                hidden = vim.fn.foldclosed(lnum) ~= -1
                fold_cache[lnum] = hidden
            end
        end
        if not hidden then
            local row = lnum - 1
            local ccol = vim.str_utfindex(
                lines[lnum - top + 1],
                "utf-32",
                m.byteidx,
                false
            )
            items[#items + 1] = {
                row = row,
                col = m.byteidx,
                dr = math.abs(row - cur_row),
                dc = math.abs(ccol - cur_ccol),
            }
        end
    end

    table.sort(items, function(a, b)
        if a.dr ~= b.dr then
            return a.dr < b.dr
        end
        if a.dc ~= b.dc then
            return a.dc < b.dc
        end
        if a.row ~= b.row then
            return a.row < b.row
        end
        return a.col < b.col
    end)
    return items
end

local function label_width(count)
    local width, cap = 1, N
    while count > cap do
        width, cap = width + 1, cap * N
    end
    return width
end

local function label_at(index, width)
    local chars, n = {}, index - 1
    for i = width, 1, -1 do
        local d = n % N
        chars[i] = LABELS:sub(d + 1, d + 1)
        n = math.floor(n / N)
    end
    return table.concat(chars)
end

local function draw(buf, matches)
    local width = label_width(#matches)
    local labels, prefixes = {}, {}
    for i, m in ipairs(matches) do
        local label = label_at(i, width)
        labels[label] = m
        for len = 1, width do
            prefixes[label:sub(1, len)] = true
        end
        vim.api.nvim_buf_set_extmark(buf, NS, m.row, m.col, {
            virt_text = { { label, "JumpLabel" } },
            virt_text_pos = "overlay",
            hl_mode = "replace",
        })
    end
    return labels, prefixes, width
end

local function pick(labels, prefixes, width)
    local typed = ""
    while true do
        local ok, ch = pcall(vim.fn.getcharstr)
        if not ok or ch == "" or ch == "\27" or ch == "\3" then
            return
        end
        typed = typed .. ch
        if not prefixes[typed] then
            return nil, typed
        end
        if #typed >= width then
            return labels[typed]
        end
    end
end

local function label_matches()
    local pat = vim.fn.getreg("/")
    if pat == "" then
        return
    end

    local buf = vim.api.nvim_get_current_buf()
    local matches = find_matches(buf, pat)
    if #matches == 0 then
        return
    end

    local hlsearch = vim.v.hlsearch
    vim.v.hlsearch = 0

    local ok, target, replay = xpcall(function()
        local labels, prefixes, width = draw(buf, matches)
        vim.cmd.redraw()
        return pick(labels, prefixes, width)
    end, debug.traceback)

    local cleared, clear_error = pcall(vim.api.nvim_buf_clear_namespace, buf, NS, 0, -1)
    vim.v.hlsearch = hlsearch
    if not ok then
        if not cleared then
            target = tostring(target) .. "\nCleanup error: " .. tostring(clear_error)
        end
        error(target, 0)
    end
    if not cleared then
        error(clear_error, 0)
    end

    if target then
        vim.cmd("normal! m'")
        vim.api.nvim_win_set_cursor(0, { target.row + 1, target.col })
    elseif replay then
        vim.api.nvim_feedkeys(replay, "mt", false)
    end
end

vim.keymap.set(
    { "n", "x" },
    "<C-n>",
    label_matches,
    { desc = "Label last search" }
)
