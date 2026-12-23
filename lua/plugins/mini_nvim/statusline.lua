local DEFAULT_LOC = "%2l:%-2v"
local ROOT_STATUSLINE_HI = "%#StatuslineRoot# [root] %*"
local UT = require("config.utils")

local statusline = require("mini.statusline")

-- Set `use_icons` to true if you have a Nerd Font
statusline.setup({ use_icons = vim.g.have_nerd_font })

local function set_root_hl()
    local ok, bamboo = pcall(require, "bamboo.palette")
    if ok and bamboo.vulgaris then
        vim.api.nvim_set_hl(0, "StatuslineRoot", {
            fg = bamboo.vulgaris.contrast,
            bg = bamboo.vulgaris.red,
            bold = true,
        })
    else
        vim.api.nvim_set_hl(0, "StatuslineRoot", { link = "ErrorMsg" })
    end
end

set_root_hl()

-- `:colorscheme` clears user-defined highlight groups
vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("StatuslineRootHl", { clear = true }),
    callback = set_root_hl,
})

local orig_section_fileinfo = statusline.section_fileinfo

--- @diagnostic disable-next-line: duplicate-set-field
statusline.section_fileinfo = function(args)
    local fileinfo = orig_section_fileinfo(args)
    local current_buf = (args and args.buf) or vim.api.nvim_get_current_buf()

    if vim.b[current_buf].su_active then
        if fileinfo == "" then
            return ROOT_STATUSLINE_HI
        end
        return ROOT_STATUSLINE_HI .. " " .. fileinfo
    end

    return fileinfo
end

-- Configure the section for cursor location:
-- default: LINE:COLUMN
-- visual, block visual and selection: show range as START:STARTCOL-END:ENDCOL
-- line-visual and line-select: START-END

--- @diagnostic disable-next-line: duplicate-set-field
statusline.section_location = function()
    local mode = vim.fn.mode()

    -- map Select modes to their Visual equivalent;
    -- getregionpos() only accepts visual types
    local vmode = mode == "s" and "v"
        or mode == "S" and "V"
        or mode == UT.CTRL_S and UT.CTRL_V
        or mode

    -- fall back in non-visual-like modes
    if not (vmode == "v" or vmode == "V" or vmode == UT.CTRL_V) then
        return DEFAULT_LOC
    end

    -- getpos('v') + getpos('.') are the selection corners
    local p1, p2 = vim.fn.getpos("v"), vim.fn.getpos(".")
    if p1[2] > p2[2] or (p1[2] == p2[2] and p1[3] > p2[3]) then
        p1, p2 = p2, p1
    end

    -- Corners suffice outside block mode; getregionpos() returns one entry per
    -- selected line, too slow to call on every redraw of a large selection
    if vmode == "V" then
        if p1[2] == p2[2] then
            return string.format("%2d", p1[2])
        end
        return string.format("%d-%d", p1[2], p2[2])
    end

    if vmode == "v" then
        -- last byte of the (possibly multibyte) character under the end corner
        local e = vim.fn.getregionpos(p2, p2, { type = "v" })[1][2]
        return string.format("%d:%d-%d:%d", p1[2], p1[3], e[2], e[3])
    end

    -- Block columns are virtual and differ per line: normalize via
    -- getregionpos
    local region = vim.fn.getregionpos(p1, p2, { type = vmode })

    if not (region and #region > 0) then
        return DEFAULT_LOC
    end

    local s = region[1][1]
    local e = region[#region][2]

    return string.format("%d:%d-%d:%d", s[2], s[3], e[2], e[3])
end

-- Show a macro-recording indicator in the mode section. Nvim's own
-- "recording @x" message is silently dropped when 'cmdheight' is 0 (no
-- cmdline row to draw it in), so mini.statusline needs its own indicator.
local orig_section_mode = statusline.section_mode

--- @diagnostic disable-next-line: duplicate-set-field
statusline.section_mode = function(args)
    local record_reg = vim.fn.reg_recording()
    if record_reg ~= "" then
        return "REC @" .. record_reg, "MiniStatuslineModeReplace"
    end
    return orig_section_mode(args)
end
