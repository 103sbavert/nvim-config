local formatting = require("plugins.languages.internal.formatting")
local lsp_actions = require("plugins.languages.internal.lsp_actions")

local FORMAT_EXPR = "v:lua.format_expr_fn()"

-- 'formatexpr' values owned by LSP: ours and the one Neovim sets on attach
-- (before LspAttach) when the option is empty. See `:help lsp-defaults`.
local LSP_FORMAT_EXPRS = {
    [FORMAT_EXPR] = true,
    ["v:lua.vim.lsp.formatexpr()"] = true,
}

--- 'formatexpr' handler, set only on buffers with a range-formatting client.
--- Returning 1 makes Vim use its builtin formatting (insert/replace-mode
--- auto-wrap).
_G.format_expr_fn = function()
    if vim.fn.mode():find("^[iR]") then
        return 1
    end

    formatting.FormatBuffer(vim.api.nvim_get_current_buf(), false, {
        start_line = vim.v.lnum,
        end_line = vim.v.lnum + vim.v.count - 1,
    })
    return 0
end

--- Syncs the capability-dependent LSP state of bufnr (action keymaps,
--- 'formatexpr', format on save) with its currently attached clients.
--- @param bufnr integer
local function sync_buffer(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end

    lsp_actions.sync_keymaps(bufnr)

    if formatting.can_range_format(bufnr) then
        vim.bo[bufnr].formatexpr = FORMAT_EXPR
    elseif LSP_FORMAT_EXPRS[vim.bo[bufnr].formatexpr] then
        vim.bo[bufnr].formatexpr = ""
    end

    local format_group = "lsp-format-buf-" .. bufnr
    if formatting.can_format(bufnr) then
        vim.api.nvim_create_autocmd("BufWritePre", {
            group = vim.api.nvim_create_augroup(format_group, { clear = true }),
            buffer = bufnr,
            callback = function(args) formatting.FormatBuffer(args.buf, false) end,
        })
    else
        pcall(vim.api.nvim_del_augroup_by_name, format_group)
    end
end

local function highlight_cursor_symbol(client, bufnr)
    local win = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_buf(win) ~= bufnr then
        return
    end
    local request_pos = vim.api.nvim_win_get_cursor(win)
    local params =
        vim.lsp.util.make_position_params(win, client.offset_encoding)

    if client:is_stopped() then
        return
    end

    client:request(
        "textDocument/documentHighlight",
        params,
        function(err, result, ctx, config)
            if err or not result then
                return
            end

            if not vim.api.nvim_buf_is_valid(bufnr) then
                return
            end

            if not vim.api.nvim_win_is_valid(win) then
                return
            end

            if vim.api.nvim_get_current_win() ~= win then
                return
            end

            if vim.api.nvim_get_current_buf() ~= bufnr then
                return
            end

            local ok, current_pos = pcall(vim.api.nvim_win_get_cursor, win)
            if not ok then
                return
            end

            if
                current_pos[1] == request_pos[1]
                and current_pos[2] == request_pos[2]
            then
                vim.lsp.buf.clear_references()
                vim.lsp.handlers["textDocument/documentHighlight"](
                    err,
                    result,
                    ctx,
                    config
                )
            end
        end,
        bufnr
    )
end

--- @param client vim.lsp.Client
--- @param bufnr integer
local function on_client_attach(client, bufnr)
    sync_buffer(bufnr)

    if client:supports_method("textDocument/documentHighlight", bufnr) then
        local highlight_augroup = vim.api.nvim_create_augroup(
            "kickstart-lsp-highlight-" .. bufnr .. "-" .. client.id,
            { clear = true }
        )

        vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
            buffer = bufnr,
            group = highlight_augroup,
            callback = function() highlight_cursor_symbol(client, bufnr) end,
        })

        vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
            buffer = bufnr,
            group = highlight_augroup,
            callback = function() vim.lsp.buf.clear_references() end,
        })

        vim.api.nvim_create_autocmd("LspDetach", {
            group = vim.api.nvim_create_augroup(
                "kickstart-lsp-detach-" .. bufnr .. "-" .. client.id,
                { clear = true }
            ),
            buffer = bufnr,
            callback = function(event)
                if
                    event.data
                    and event.data.client_id
                    and event.data.client_id ~= client.id
                then
                    return
                end

                vim.api.nvim_clear_autocmds({
                    group = highlight_augroup,
                })

                if
                    #vim.lsp.get_clients({
                        bufnr = bufnr,
                        method = "textDocument/documentHighlight",
                    }) == 0
                then
                    vim.lsp.buf.clear_references()
                end
            end,
        })
    end

    local toggle_hints = function()
        if not vim.api.nvim_buf_is_valid(bufnr) then
            return "Buffer no longer valid", true
        end

        local enabled = not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
        vim.lsp.inlay_hint.enable(enabled, { bufnr = bufnr })
        return enabled and "Inlay hints enabled" or "Inlay hints disabled", true
    end

    if client:supports_method("textDocument/inlayHint", bufnr) then
        if type(_G.map_toggle_key) == "function" then
            _G.map_toggle_key("h", toggle_hints, "Inlay [h]ints", "n", {
                buffer = bufnr,
            })
        end
    end
end

local lsp_highlight_augroup =
    vim.api.nvim_create_augroup("highlights-lsp-attach", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
    group = lsp_highlight_augroup,
    callback = function(event)
        local client = vim.lsp.get_client_by_id(event.data.client_id)

        if not client then
            return
        end

        on_client_attach(client, event.buf)
    end,
})

vim.api.nvim_create_autocmd("LspDetach", {
    group = lsp_highlight_augroup,
    -- The detaching client is still attached while LspDetach runs
    callback = function(event)
        vim.schedule(function() sync_buffer(event.buf) end)
    end,
})

vim.lsp.handlers["client/registerCapability"] = (function(overridden)
    --- @type lsp.Handler
    return function(err, res, ctx)
        local result = overridden(err, res, ctx)
        local client = vim.lsp.get_client_by_id(ctx.client_id)
        if not client then
            return result
        end

        if ctx.bufnr then
            if vim.api.nvim_buf_is_valid(ctx.bufnr) then
                on_client_attach(client, ctx.bufnr)
            end
        else
            for bufnr in pairs(client.attached_buffers) do
                on_client_attach(client, bufnr)
            end
        end

        return result
    end
end)(vim.lsp.handlers["client/registerCapability"])

vim.lsp.handlers["client/unregisterCapability"] = (function(overridden)
    --- @type lsp.Handler
    return function(err, res, ctx)
        local result = overridden(err, res, ctx)
        local client = vim.lsp.get_client_by_id(ctx.client_id)

        if not client then
            return result
        end

        if ctx.bufnr then
            sync_buffer(ctx.bufnr)
        else
            for bufnr in pairs(client.attached_buffers) do
                sync_buffer(bufnr)
            end
        end

        return result
    end
end)(vim.lsp.handlers["client/unregisterCapability"])
