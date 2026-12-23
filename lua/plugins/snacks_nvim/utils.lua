local M = {}

local function get_clean_stdpath(varname)
    local v = os.getenv(varname)
    if not v or v == "" then
        return nil
    end
    local s = v:gsub("/+$", "")
    return s == "" and "/" or s
end

local home = get_clean_stdpath("HOME")
local function xdg(varname, fallback_suffix)
    return get_clean_stdpath(varname)
        or (home and home .. fallback_suffix or nil)
end

local large_dirs = {
    home,
    xdg("XDG_CONFIG_HOME", "/.config"),
    xdg("XDG_STATE_HOME", "/.local/state"),
    xdg("XDG_DATA_HOME", "/.local/share"),
    xdg("XDG_CACHE_HOME", "/.cache"),
}

--- Returns the picker `hidden` value for a directory.
--- `true` shows hidden files, `false` hides them.
function M.should_show_hidden(raw)
    if raw == nil or raw == "" or home == nil then
        return true
    end

    local s = raw:gsub("/+$", "")
    local cwd = s == "" and "/" or s

    if vim.fs.relpath(home, cwd) == nil then
        return false
    end

    for _, d in ipairs(large_dirs) do
        if cwd == d then
            return false
        end
    end

    return true
end

--- Wraps `snacks.picker.source.lsp.request` to display a spinner
--- notification while awaiting the LSP response.
---@param original_lsp_request fun(buf: integer, method: string, params: table, cb: fun(...)): any
---@return fun(buf: integer, method: string, params: table, cb: fun(...)): any
function M.custom_lsp_request(original_lsp_request)
    return function(buf, method, params, cb)
        local spinner_id = "await_lsp_" .. tostring(buf) .. method

        vim.schedule(function()
            Snacks.notifier.notify("Waiting for LSP", "info", {
                id = spinner_id,
                title = "Snacks picker",
                timeout = false,
                opts = function(notif) notif.icon = Snacks.util.spinner() end,
            })
        end)

        original_lsp_request(buf, method, params, cb)

        vim.schedule(function() Snacks.notifier.hide(spinner_id) end)
    end
end

--- Wraps `snacks.picker.source.explorer.explorer` so the tree view is only
--- used while the filter is empty. The user preference is kept in `tree_pref`.
--- @param original fun(opts: table, ctx: table): any
--- @return fun(opts: table, ctx: table): any
function M.explorer_tree_finder(original)
    return function(opts, ctx)
        local p = ctx.picker
        if p.tree_pref == nil then
            p.tree_pref = opts.tree
        end

        local tree = p.tree_pref and ctx.filter:is_empty()
        opts.tree = tree
        opts.formatters.file.filename_only = tree

        return original(opts, ctx)
    end
end

--- Toggles the stored explorer tree preference and refreshes the picker.
--- @param p snacks.Picker
function M.explorer_toggle_tree(p)
    local cur = p.tree_pref
    if cur == nil then
        ---@diagnostic disable-next-line: undefined-field explorer opts defines it
        cur = p.opts.tree
    end
    ---@diagnostic disable-next-line: inject-field
    p.tree_pref = not cur

    p:refresh()
end

--- @type snacks.picker.layout.Config
local dropdown_layout = {
    layout = {
        backdrop = false,
        row = 1,
        width = 0.8,
        min_width = 80,
        height = 0.8,
        border = "none",
        box = "vertical",
        { win = "preview", title = "{preview}", height = 0.7, border = true },
        {
            box = "vertical",
            border = true,
            title = "{title} {live} {flags}",
            title_pos = "center",
            height = 0.5,
            { win = "input", height = 1, border = "bottom" },
            { win = "list", border = "none" },
        },
    },
}

--- @type snacks.picker.layout.Config
M.files_layout = {
    hidden = { "preview" },
    layout = {
        box = "horizontal",
        position = "float",
        row = 1,
        col = vim.o.columns - 2,
        width = vim.o.columns - 2,
        height = vim.o.lines - 2,
        border = "none",
        backdrop = false,
        {
            win = "preview",
            title = "{preview}",
            border = "rounded",
        },
        {
            box = "vertical",
            width = math.floor(vim.o.columns * 0.24),
            {
                win = "input",
                height = 1,
                title = "{title} {live} {flags}",
                border = "rounded",
                title_pos = "center",
            },
            {
                win = "list",
                border = "rounded",
            },
        },
    },
}

--- @type snacks.picker.Config
M.lines_config = {
    layout = "ivy_split",
    jump = { close = false },
    auto_close = false,
    focus = "input",
    win = {
        input = { minimal = true },
        list = { minimal = true },
    },
}

--- @type snacks.picker.Config
M.qf_config = {
    layout = "ivy_split",
    jump = { close = false },
    auto_close = false,
    focus = "list",
    win = {
        input = { minimal = true },
        list = { minimal = true },
    },
}

---@type snacks.picker.Config
M.dropdown_conf = {
    layout = dropdown_layout,
    focus = "list",
    show_delay = math.huge,
    win = {
        input = { minimal = true },
        list = { minimal = true },
    },
}

---@type snacks.picker.Config
M.dropdown_input_conf = {
    layout = dropdown_layout,
    focus = "input",
    show_delay = math.huge,
    win = {
        input = { minimal = true },
        list = { minimal = true },
    },
}

--- A place the grep operator can search, offered after the motion.
--- @class GrepTarget
--- @field mnemonic string single-character selector key
--- @field label string label shown after the mnemonic in the target picker
--- @field source string snacks picker source, e.g. "grep"
--- @field opts? snacks.picker.Config picker config; omit for the source's default
--- @field regex boolean `true`: the source searches with rg, so the query is
--- regex-escaped into `search`. `false`: the picker filters its own items,
--- so the query goes unescaped into `pattern`.

--- Targets offered by the `grep_opfunc` operator, in display order.
--- None of characters inside [,] accross all the optiosn must be present in
--- the rest of `GrepTarget.label` so pressing the char alone only filters the
--- option that has it
--- @type GrepTarget[]
local grep_targets = {
    {
        mnemonic = "z",
        label = "Workspace",
        source = "grep",
        regex = true,
        opts = M.dropdown_input_conf,
    },
    {
        mnemonic = "v",
        label = "Open buffers",
        source = "grep_buffers",
        regex = true,
        opts = M.dropdown_input_conf,
    },
    {
        mnemonic = "m",
        label = "Current buffer",
        source = "lines",
        regex = false,
    },
}

local region_types = { char = "v", line = "V", block = "\22" }

--- Escapes ripgrep (Rust regex) metacharacters so `text` matches literally.
---@param text string
---@return string
local function escape_regex(text)
    return (text:gsub("[\\.+*?()|%[%]{}^$]", "\\%0"))
end

--- Opens `target` seeded with `query` as a literal match; the matcher is
--- non-fuzzy.
---@param target GrepTarget
---@param query string?
local function open_target(target, query)
    local seed = { matcher = { fuzzy = false } }

    if query ~= nil then
        if target.regex then
            seed.search = escape_regex(query)
        else
            seed.pattern = query
        end
    end

    Snacks.picker.pick(
        target.source,
        vim.tbl_extend("force", target.opts or {}, seed)
    )
end

--- Reads the single-line text (operand) covered by the last motion or selection.
---@param motion_type "char"|"line"|"block"
---@return string? text, string? err
local function get_op_text(motion_type)
    local start_pos = vim.fn.getpos("'[")
    local end_pos = vim.fn.getpos("']")

    if start_pos[2] ~= end_pos[2] then
        return nil, "multi-line text is not supported"
    end

    local text = vim.fn.getregion(start_pos, end_pos, {
        type = region_types[motion_type],
    })[1]

    if not text or text == "" then
        return nil
    end

    return text
end

--- Opens the Snacks selector with grep targets to search in
--- @param prompt string prompt to show in the selector winodw
--- @param query? string query string to use for intiiating the search
function M.select_grep_target(prompt, query)
    Snacks.picker.select(grep_targets, {
        prompt = prompt or "Select grep target",
        format_item = function(target, supports_chunks)
            if supports_chunks then
                return {
                    { "[" .. target.mnemonic .. "]", "SnacksPickerLabel" },
                    { " " .. target.label },
                }
            end
            return "[" .. target.mnemonic .. "] " .. target.label
        end,
    }, function(target)
        if target then
            open_target(target, query)
        end
    end)
end

--- `operatorfunc` target: asks which `grep_targets` entry to search the
--- motion's text in, then opens it.
---@param motion_type "char"|"line"|"block"
local function grep_opfunc(motion_type)
    local query, err = get_op_text(motion_type)

    if err then
        vim.notify("Grep: " .. err, vim.log.levels.WARN)
    end

    if not query then
        return
    end

    M.select_grep_target("Grep: " .. query, query)
end

--- `expr` mapping for the grep operator.
---@return string
function M.grep_operator()
    vim.o.operatorfunc = grep_opfunc
    return "g@"
end

return M
