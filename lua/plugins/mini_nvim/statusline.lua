-- mini.statusline, laid out as:
--  [mode] [git diff] [filename] ... [lsp diagnostics fileinfo] [search location]
-- with section overrides:
--  fileinfo:    badges for buffer states ([chezmoi], [root]) before the info
--  lsp:         plug glyph, one dot per attached server
--  location:    selection range in Visual and Select modes
--  mode:        short mode labels, macro-recording indicator

local UT = require("config.utils")
local statusline = require("mini.statusline")

-- [[ layout ]]

--- mini's default sections, with lsp and diagnostics beside the file info
--- @return string
local function active_content()
    local mode, mode_hl = statusline.section_mode({ trunc_width = 120 })
    local git = statusline.section_git({ trunc_width = 40 })
    local diff = statusline.section_diff({ trunc_width = 75 })
    local diagnostics = statusline.section_diagnostics({ trunc_width = 75 })
    local filename = statusline.section_filename({ trunc_width = 140 })
    local lsp = statusline.section_lsp({ trunc_width = 75 })
    local fileinfo = statusline.section_fileinfo({ trunc_width = 120 })
    local search = statusline.section_searchcount({ trunc_width = 75 })
    local location = statusline.section_location({ trunc_width = 75 })

    return statusline.combine_groups({
        { hl = mode_hl, strings = { mode } },
        { hl = "MiniStatuslineDevinfo", strings = { git, diff } },
        "%<", -- truncate from here
        { hl = "MiniStatuslineFilename", strings = { filename } },
        "%=", -- right-align from here
        {
            hl = "MiniStatuslineFileinfo",
            strings = { lsp, diagnostics, fileinfo },
        },
        { hl = mode_hl, strings = { search, location } },
    })
end

statusline.setup({
    use_icons = vim.g.have_nerd_font,
    content = { active = active_content },
})

-- [[ fileinfo: buffer badges ]]

--- Badges shown, in this order, when buffer variable `var` is truthy. The
--- variables are set by the modules that detect the state (`config.su`,
--- `plugins.chezmoi.autocmd`).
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

--- Badge colors come from the bamboo palette when available.
local function set_badge_hls()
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
end

set_badge_hls()

-- `:colorscheme` clears user-defined highlight groups
vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("StatuslineBadgeHl", { clear = true }),
    callback = set_badge_hls,
})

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

local default_fileinfo = statusline.section_fileinfo

--- @diagnostic disable-next-line: duplicate-set-field
statusline.section_fileinfo = function(args)
    local parts = active_badges((args and args.buf) or 0)
    local fileinfo = default_fileinfo(args)
    if fileinfo ~= "" then
        parts[#parts + 1] = fileinfo
    end
    return table.concat(parts, " ")
end

-- [[ lsp: plug glyph, dots ]]

--- `md-power_plug_outline`; nil keeps mini's text label without a Nerd Font
local LSP_ICON = vim.g.have_nerd_font and "\u{F1425}" or nil

local default_lsp = statusline.section_lsp

--- @diagnostic disable-next-line: duplicate-set-field
statusline.section_lsp = function(args)
    -- mini marks each attached server with "+"
    local opts = vim.tbl_extend("force", args or {}, { icon = LSP_ICON })
    local lsp = default_lsp(opts)
    return (lsp:gsub("%+", "\u{B7}"))
end

-- [[ location: selection range ]]
-- Normal:                LINE:COLUMN
-- Visual, block, Select: START:STARTCOL-END:ENDCOL
-- Line-visual/select:    START-END

local DEFAULT_LOC = "%2l:%-2v"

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

--- @diagnostic disable-next-line: duplicate-set-field
statusline.section_location = function()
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

-- [[ mode: short labels, macro recording ]]
-- Nvim's own "recording @x" message is dropped when 'cmdheight' is 0 (no
-- cmdline row to draw it in)

--- Label per mode() (its first character); the highlight is mini's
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

local default_mode = statusline.section_mode

--- @diagnostic disable-next-line: duplicate-set-field
statusline.section_mode = function(args)
    local register = vim.fn.reg_recording()
    if register ~= "" then
        return "REC @" .. register, "MiniStatuslineModeReplace"
    end

    local label, hl = default_mode(args)
    return MODE_LABELS[vim.fn.mode()] or label, hl
end
