local formatting = require("plugins.languages.internal.formatting")
local lsp_actions = require("plugins.languages.internal.lsp_actions")

_G.format_expr_fn = function()
    if vim.fn.mode() == "i" then
        return 1
    end
    formatting.FormatBuffer(vim.api.nvim_get_current_buf(), false)
    return 0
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
    lsp_actions.sync_keymaps(bufnr)

    vim.bo[bufnr].formatexpr = "v:lua.format_expr_fn()"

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

    if client:supports_method("textDocument/formatting", bufnr) then
        local format_augroup = vim.api.nvim_create_augroup(
            "lsp-format-buf-" .. bufnr,
            { clear = true }
        )

        vim.api.nvim_create_autocmd("BufWritePre", {
            group = format_augroup,
            buffer = bufnr,
            callback = function(args) formatting.FormatBuffer(args.buf, false) end,
        })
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
            if vim.api.nvim_buf_is_valid(ctx.bufnr) then
                lsp_actions.sync_keymaps(ctx.bufnr)
            end
        else
            for bufnr in pairs(client.attached_buffers) do
                lsp_actions.sync_keymaps(bufnr)
            end
        end

        return result
    end
end)(vim.lsp.handlers["client/unregisterCapability"])
