-- mini.statusline, laid out as:
--  [mode] [git diff] [filename] ... [lsp diagnostics fileinfo] [search location]
-- with section overrides, left to right:
--  mode:        short mode labels, macro-recording indicator
--  git:         branch glyph in the Git logo color
--  diff:        diff glyphs with counts in git sign colors, hidden when clean
--  filename:    brighter than mini's
--  lsp:         plug glyph, one dot per attached server
--  diagnostics: severity glyphs with counts in diagnostic colors
--  fileinfo:    badges for buffer states ([chezmoi], [root]) before the info,
--               size in B/K/M/G
--  location:    selection range in Visual and Select modes
--
-- File order: appearance (every label, glyph and color), helpers, sections in
-- the order above, layout, highlights.

---@diagnostic disable: duplicate-set-field

local UT = require("config.utils")
local statusline = require("mini.statusline")

local NERD_FONT = vim.g.have_nerd_font == true

-- [[ appearance ]]

--- Mode label per mode() (its first character); the highlight is mini's
local MODE_LABELS = {
    ["n"] = "NORM",
    ["v"] = "VIS",
    ["V"] = "V-L",
    [UT.CTRL_V] = "V-B",
    ["s"] = "SEL",
    ["S"] = "S-L",
    [UT.CTRL_S] = "S-B",
    ["i"] = "INS",
    ["R"] = "REP",
    ["c"] = "CMD",
    ["r"] = "PROM",
    ["!"] = "SH!",
    ["t"] = "TERM",
}

-- Softer, more orange variant of the Git logo color (#F05032)
local GIT_LOGO_COLOR = "#E79055"

--- @param g string any string glyph to pad
--- @param dir? "start"|"end" position at which to add the padding
local pad_glyph = function(g, dir) return dir == "end" and " " .. g or g .. " " end

--- append ' ' (space) for padding
local DIFF_SIGNS = vim.tbl_map(pad_glyph, UT.diff_glyphs[NERD_FONT])

--- File name foreground relative to mini's filename group
local FILENAME_BRIGHTNESS = 1.6

--- `md-power_plug_outline`; nil keeps mini's text label without a Nerd Font
local LSP_ICON = NERD_FONT and "󱐥" or nil

--- Mark per attached server (middle dot)
local LSP_SERVER_MARK = "·"

local DIAGNOSTIC_GLYPHS = vim.tbl_map(pad_glyph, UT.diag_glyphs[NERD_FONT])

--- Badges shown, in this order, when buffer variable `var` is truthy. The
--- variables are set by the modules that detect the state (`config.su`,
--- `plugins.chezmoi.autocmd`). `color` names a bamboo palette entry.
--- @type { var: string, label: string, hl: string, color: string, fallback: string }[]
local BADGES = {
    {
        var = "czm_src",
        label = "chezmoi",
        hl = "StatuslineChezmoi",
        color = "purple",
        fallback = "DiagnosticInfo",
    },
    {
        var = "su_active",
        label = "root",
        hl = "StatuslineRoot",
        color = "red",
        fallback = "ErrorMsg",
    },
}

--- Size units, largest first; bytes below 1K
local SIZE_UNITS = { { 2 ^ 30, "G" }, { 2 ^ 20, "M" }, { 2 ^ 10, "K" } }

--- Location outside Visual and Select modes: line (3 wide), virtual column
local DEFAULT_LOC = "%3l:%-2v"

-- [[ helpers ]]

--- @class StatuslineCount
--- @field key string|integer Key of the number in the counts table
--- @field sign string Text before the number
--- @field hl string Highlight group of the item
--- @field from string Group whose foreground the item takes
--- @field fallback? string Group used when `from` has no foreground

--- @param specs StatuslineCount[] Items in display order
--- @param counts table<string|integer, integer>
--- @param group string Highlight group of the surrounding statusline group
--- @return string `<sign><n>` items for non-zero counts, "" when all are zero
local function colored_counts(specs, counts, group)
    local parts = {}
    for _, spec in ipairs(specs) do
        local n = counts[spec.key] or 0
        if n > 0 then
            parts[#parts + 1] = ("%%#%s#%s%d"):format(spec.hl, spec.sign, n)
        end
    end
    if #parts == 0 then
        return ""
    end
    return table.concat(parts, " ") .. "%#" .. group .. "#"
end

--- Gives each item the foreground of its source group on the background of the
--- statusline group it is shown in.
--- @param specs StatuslineCount[]
--- @param group string
local function set_count_hls(specs, group)
    local bg = vim.api.nvim_get_hl(0, { name = group, link = false }).bg
    for _, spec in ipairs(specs) do
        local fg = vim.api.nvim_get_hl(0, { name = spec.from, link = false }).fg
        if not fg and spec.fallback then
            fg =
                vim.api.nvim_get_hl(0, { name = spec.fallback, link = false }).fg
        end
        vim.api.nvim_set_hl(0, spec.hl, { fg = fg, bg = bg })
    end
end

--- @param color integer `0xRRGGBB`
--- @param factor number Multiplier for each channel, clamped to 255
--- @return integer
local function scale_color(color, factor)
    local scaled = 0
    for shift = 16, 0, -8 do
        local channel = math.floor(color / 2 ^ shift) % 256
        scaled = scaled * 256
            + math.min(255, math.floor(channel * factor + 0.5))
    end
    return scaled
end

-- [[ mode: short labels, macro recording ]]
-- Nvim's own "recording @x" message is dropped when 'cmdheight' is 0 (no
-- cmdline row to draw it in)

local default_mode = statusline.section_mode

--- Width of the longest MODE_LABELS entry; labels are left-padded to it
local MODE_WIDTH = 0
for _, label in pairs(MODE_LABELS) do
    MODE_WIDTH = math.max(MODE_WIDTH, vim.fn.strdisplaywidth(label))
end

statusline.section_mode = function(args)
    local register = vim.fn.reg_recording()
    if register ~= "" then
        return ("%-" .. MODE_WIDTH .. "s"):format("REC @" .. register),
            "MiniStatuslineModeReplace"
    end

    local label, hl = default_mode(args)
    label = MODE_LABELS[vim.fn.mode()] or label:sub(1, MODE_WIDTH)
    return ("%-" .. MODE_WIDTH .. "s"):format(label), hl
end

-- [[ git: logo-colored glyph ]]

local default_git = statusline.section_git

statusline.section_git = function(args)
    -- mini decides visibility and builds "<icon> <branch>"
    local plain = default_git(args)
    if plain == "" or not NERD_FONT then
        return plain
    end

    local icon, branch = plain:match("^(%S+) (.*)$")
    return ("%%#StatuslineGitIcon#%s%%#MiniStatuslineDevinfo# %s"):format(
        icon,
        branch
    )
end

-- [[ diff: colored counts ]]

--- gitsigns counts, taking the colors of the git signs (core diff groups when
--- the colorscheme lacks them)
--- @type StatuslineCount[]
local DIFF_COUNTS = {
    {
        key = "added",
        sign = DIFF_SIGNS.added,
        hl = "StatuslineDiffAdd",
        from = "GitSignsAdd",
        fallback = "Added",
    },
    {
        key = "changed",
        sign = DIFF_SIGNS.changed,
        hl = "StatuslineDiffChange",
        from = "GitSignsChange",
        fallback = "Changed",
    },
    {
        key = "removed",
        sign = DIFF_SIGNS.removed,
        hl = "StatuslineDiffDelete",
        from = "GitSignsDelete",
        fallback = "Removed",
    },
}

local default_diff = statusline.section_diff

statusline.section_diff = function(args)
    -- mini decides visibility (truncation, git buffer); counts show without an
    -- icon
    local status = vim.b.gitsigns_status_dict
    if default_diff(args) == "" or not status then
        return ""
    end
    return colored_counts(DIFF_COUNTS, status, "MiniStatuslineDevinfo")
end

-- [[ lsp: plug glyph, dots ]]

local default_lsp = statusline.section_lsp

statusline.section_lsp = function(args)
    -- mini marks each attached server with "+"
    local opts = vim.tbl_extend("force", args or {}, { icon = LSP_ICON })
    local lsp = default_lsp(opts)
    return (lsp:gsub("%+", LSP_SERVER_MARK))
end

-- [[ diagnostics: glyphs and counts ]]

--- Per severity, most severe first: `<glyph> <n>` in its Diagnostic* color
--- @type StatuslineCount[]
local DIAGNOSTIC_COUNTS = vim.tbl_map(function(name)
    local severity = vim.diagnostic.severity[name]
    local suffix = name:sub(1, 1) .. name:sub(2):lower() -- e.g. "Error"
    return {
        key = severity,
        sign = DIAGNOSTIC_GLYPHS[severity],
        hl = "StatuslineDiagnostic" .. suffix,
        from = "Diagnostic" .. suffix,
    }
end, { "ERROR", "WARN", "INFO", "HINT" })

local default_diagnostics = statusline.section_diagnostics

statusline.section_diagnostics = function(args)
    -- mini decides visibility (truncation, disabled, none present)
    if default_diagnostics(args) == "" then
        return ""
    end
    local counts = vim.diagnostic.count(0)
    return colored_counts(DIAGNOSTIC_COUNTS, counts, "MiniStatuslineFileinfo")
end

-- [[ fileinfo: badges, size ]]

--- Statusline item: badge label in its highlight group, then back to the
--- fileinfo group
local BADGE_FMT = "%%#%s# [%s] %%#MiniStatuslineFileinfo#"

--- @param buf integer
--- @return string[] Badge items for the active buffer states
local function active_badges(buf)
    local parts = {}
    for _, badge in ipairs(BADGES) do
        if vim.b[buf][badge.var] then
            parts[#parts + 1] = BADGE_FMT:format(badge.hl, badge.label)
        end
    end
    return parts
end

--- @return string Size of the current buffer's contents, e.g. `1.23K`
local function buffer_size()
    local size = math.max(vim.fn.line2byte(vim.fn.line("$") + 1) - 1, 0)
    for _, unit in ipairs(SIZE_UNITS) do
        if size >= unit[1] then
            return ("%.2f%s"):format(size / unit[1], unit[2])
        end
    end
    return size .. "B"
end

local default_fileinfo = statusline.section_fileinfo

statusline.section_fileinfo = function(args)
    local parts = active_badges((args and args.buf) or 0)
    -- mini ends untruncated file info with its size (`123B`, `1.23KiB`,
    -- `1.23MiB`)
    local fileinfo =
        default_fileinfo(args):gsub("[%d.]+[KM]?i?B$", buffer_size, 1)
    if fileinfo ~= "" then
        parts[#parts + 1] = fileinfo
    end
    return table.concat(parts, " ")
end

-- [[ location: selection range ]]
-- Normal:                LINE:COLUMN
-- Visual, block, Select: START:STARTCOL-END:ENDCOL
-- Line-visual/select:    START-END

--- Visual type of each Visual and Select mode (getregionpos() only accepts
--- Visual types).
local VISUAL_TYPE = {
    ["v"] = "v",
    ["V"] = "V",
    [UT.CTRL_V] = UT.CTRL_V,
    ["s"] = "v",
    ["S"] = "V",
    [UT.CTRL_S] = UT.CTRL_V,
}

--- @return integer[] start, integer[] end Selection corners as getpos() lists,
--- in buffer order
local function selection_corners()
    local p1, p2 = vim.fn.getpos("v"), vim.fn.getpos(".")
    if p1[2] > p2[2] or (p1[2] == p2[2] and p1[3] > p2[3]) then
        return p2, p1
    end
    return p1, p2
end

statusline.section_location = function(_)
    local vtype = VISUAL_TYPE[vim.fn.mode()]
    if not vtype then
        return DEFAULT_LOC
    end

    -- Corners suffice outside block mode; getregionpos() over the whole
    -- selection returns one entry per line, too slow on every redraw
    local s, e = selection_corners()

    if vtype == "V" then
        if s[2] == e[2] then
            return ("%2d"):format(s[2])
        end
        return ("%d-%d"):format(s[2], e[2])
    end

    if vtype == "v" then
        -- last byte of the (possibly multibyte) character under the end corner
        local e_last = vim.fn.getregionpos(e, e, { type = "v" })[1][2]
        return ("%d:%d-%d:%d"):format(s[2], s[3], e_last[2], e_last[3])
    end

    -- Block columns are virtual and differ per line: normalize via
    -- getregionpos
    local region = vim.fn.getregionpos(s, e, { type = vtype })
    if #region == 0 then
        return DEFAULT_LOC
    end

    local first, last = region[1][1], region[#region][2]
    return ("%d:%d-%d:%d"):format(first[2], first[3], last[2], last[3])
end

-- [[ layout ]]

--- mini's default sections, with lsp and diagnostics beside the file info
--- @return string
local function active_content()
    local mode, mode_hl = statusline.section_mode({ trunc_width = 120 })
    local git = statusline.section_git({ trunc_width = 40 })
    local diff = statusline.section_diff({ trunc_width = 75 })
    local filename = statusline.section_filename({ trunc_width = 140 })
    local lsp = statusline.section_lsp({ trunc_width = 75 })
    local diagnostics = statusline.section_diagnostics({ trunc_width = 75 })
    local fileinfo = statusline.section_fileinfo({ trunc_width = 120 })
    local search = statusline.section_searchcount({ trunc_width = 75 })
    local location = statusline.section_location({ trunc_width = 75 })

    return statusline.combine_groups({
        { hl = mode_hl, strings = { mode } },
        { hl = "MiniStatuslineDevinfo", strings = { git, diff } },
        "%<", -- truncate from here
        { hl = "StatuslineFilename", strings = { filename } },
        "%=", -- right-align from here
        {
            hl = "MiniStatuslineFileinfo",
            strings = { lsp, diagnostics, fileinfo },
        },
        { hl = mode_hl, strings = { search, location } },
    })
end

statusline.setup({
    use_icons = NERD_FONT,
    content = { active = active_content },
})

-- [[ highlights ]]

--- Badges use the bamboo palette when available; the file name brightens
--- mini's filename group; the other items sit on the background of their
--- statusline group.
local function set_highlights()
    local ok, palette = pcall(require, "bamboo.palette")
    local colors = ok and palette.vulgaris

    for _, badge in ipairs(BADGES) do
        if colors then
            vim.api.nvim_set_hl(0, badge.hl, {
                fg = colors.contrast,
                bg = colors[badge.color],
                bold = true,
            })
        else
            vim.api.nvim_set_hl(0, badge.hl, { link = badge.fallback })
        end
    end

    local bg = vim.api.nvim_get_hl(0, {
        name = "MiniStatuslineDevinfo",
        link = false,
    }).bg
    local git_icon = { fg = GIT_LOGO_COLOR, bg = bg }
    vim.api.nvim_set_hl(0, "StatuslineGitIcon", git_icon)

    set_count_hls(DIFF_COUNTS, "MiniStatuslineDevinfo")
    set_count_hls(DIAGNOSTIC_COUNTS, "MiniStatuslineFileinfo")

    local filename = vim.api.nvim_get_hl(0, {
        name = "MiniStatuslineFilename",
        link = false,
    })
    local brighter = filename.fg
        and scale_color(filename.fg, FILENAME_BRIGHTNESS)
    vim.api.nvim_set_hl(
        0,
        "StatuslineFilename",
        vim.tbl_extend("force", filename, { fg = brighter })
    )
end

set_highlights()

-- `:colorscheme` clears user-defined highlight groups
vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("StatuslineHl", { clear = true }),
    callback = set_highlights,
})
