--- @class LspKeyConfig
--- @field action fun(bufnr: integer) Callback executed for standard language servers.
--- @field description string Documentation string for the keymap decoration.
--- @field capability? string Optional LSP method required to enable this keymap.
--- @field modes? string|string[] Optional mode override for this keymap or nil to use 'normal'.

local M = {}

local formatting = require("plugins.languages.internal.formatting")

-- LSP keybinds/actions with no Snacks dependency
--- @type table<string, LspKeyConfig>
local lsp_actions = {
    ["<leader>ln"] = {
        description = "Re[n]ame Symbol",
        action = function() return vim.lsp.buf.rename() end,
        capability = "textDocument/rename",
    },
    ["ga"] = {
        description = "Code [a]ction",
        action = function()
            return vim.lsp.buf.code_action({
                context = {
                    only = {
                        "",
                        "quickfix",
                        "refactor",
                        "refactor.extract",
                        "refactor.inline",
                        "refactor.move",
                        "refactor.rewrite",
                        "source",
                        "source.organizeImports",
                        "source.fixAll",
                    },
                },
            })
        end,
        capability = "textDocument/codeAction",
        modes = { "n", "x" },
    },
    ["<leader>f"] = {
        description = "[f]ormat buffer",
        modes = { "n", "x" },
        capability = "textDocument/formatting",
        action = function(bufnr) formatting.FormatBuffer(bufnr, true) end,
    },
}

--- @param capability? vim.lsp.protocol.Method.ClientToServer
--- @param bufnr? integer
--- @return boolean
local function has_clients(capability, bufnr)
    bufnr = (not bufnr or bufnr == 0) and vim.api.nvim_get_current_buf()
        or bufnr
    return #vim.lsp.get_clients({ bufnr = bufnr, method = capability }) > 0
end

--- @param bufnr integer
--- @param mode string
--- @param lhs string
--- @return vim.api.keyset.get_keymap? keymap Buffer-local mapping for lhs, if any
local function get_buf_keymap(bufnr, mode, lhs)
    local lhsraw = vim.keycode(lhs)
    for _, keymap in ipairs(vim.api.nvim_buf_get_keymap(bufnr, mode)) do
        if keymap.lhsraw == lhsraw then
            return keymap
        end
    end
end

--- Sets or deletes the buffer-local LSP action keymaps of bufnr according to
--- the capabilities of its attached clients. Buffer-local mappings not created
--- here (e.g. from an ftplugin) are left untouched.
--- @param bufnr integer
function M.sync_keymaps(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end

    for key, lsp_config in pairs(lsp_actions) do
        local modes = lsp_config.modes or "n"
        modes = type(modes) == "table" and modes or { modes }
        local enabled = has_clients(lsp_config.capability, bufnr)

        for _, mode in ipairs(modes) do
            local existing = get_buf_keymap(bufnr, mode, key)
            local owned = existing and existing.desc == lsp_config.description

            if enabled and (not existing or owned) then
                vim.keymap.set(
                    mode,
                    key,
                    function() lsp_config.action(bufnr) end,
                    { buffer = bufnr, desc = lsp_config.description }
                )
            elseif not enabled and owned then
                vim.keymap.del(mode, key, { buffer = bufnr })
            end
        end
    end
end

return M
