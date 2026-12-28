local NAMESPACE = vim.api.nvim_create_namespace("jump")
local LABELS = "abcdefghijklmnopqrstuvwxyz"
local ALPHABET_SIZE = #LABELS

vim.api.nvim_set_hl(0, "JumpLabel", { link = "CurSearch", default = true })

local function find_matches(buf, search_pattern)
    local cursor = vim.api.nvim_win_get_cursor(0)
    local cursor_row = cursor[1] - 1
    local top, bot = vim.fn.line("w0"), vim.fn.line("w$")

    ---@type { lnum: integer, byteidx: integer, text: string }[]
    local found = vim.fn.matchbufline(buf, search_pattern, top, bot)

    local lines = vim.api.nvim_buf_get_lines(buf, top - 1, bot, false)
    local cursor_line = lines[cursor[1] - top + 1] or ""
    -- Cursor and match columns are byte offsets; distances use codepoint columns.
    -- Non-strict conversion clamps virtual cursor columns to the line end.
    local cursor_char_col =
        vim.str_utfindex(cursor_line, "utf-32", cursor[2], false)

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
            local match_char_col = vim.str_utfindex(
                lines[lnum - top + 1],
                "utf-32",
                m.byteidx
            )
            items[#items + 1] = {
                row = row,
                col = m.byteidx,
                row_distance = math.abs(row - cursor_row),
                col_distance = math.abs(match_char_col - cursor_char_col),
            }
        end
    end

    table.sort(items, function(a, b)
        if a.row_distance ~= b.row_distance then
            return a.row_distance < b.row_distance
        end
        if a.col_distance ~= b.col_distance then
            return a.col_distance < b.col_distance
        end
        if a.row ~= b.row then
            return a.row < b.row
        end
        return a.col < b.col
    end)
    return items
end

local function label_width(count)
    local width, capacity = 1, ALPHABET_SIZE
    while count > capacity do
        width, capacity = width + 1, capacity * ALPHABET_SIZE
    end
    return width
end

local function label_at(index, width)
    local chars, n = {}, index - 1
    for i = width, 1, -1 do
        local d = n % ALPHABET_SIZE
        chars[i] = LABELS:sub(d + 1, d + 1)
        n = math.floor(n / ALPHABET_SIZE)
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
        vim.api.nvim_buf_set_extmark(buf, NAMESPACE, m.row, m.col, {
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
        local ok, char = pcall(vim.fn.getcharstr)
        if not ok or char == "" or char == "\27" or char == "\3" then
            return
        end
        typed = typed .. char
        if not prefixes[typed] then
            return nil, typed
        end
        if #typed >= width then
            return labels[typed]
        end
    end
end

local function label_matches()
    local search_pattern = vim.fn.getreg("/")
    if search_pattern == "" then
        return
    end

    local buf = vim.api.nvim_get_current_buf()
    local matches = find_matches(buf, search_pattern)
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

    local cleared, clear_error = pcall(
        vim.api.nvim_buf_clear_namespace,
        buf,
        NAMESPACE,
        0,
        -1
    )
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
    "n",
    "<C-n>",
    label_matches,
    { desc = "Label last search" }
)
