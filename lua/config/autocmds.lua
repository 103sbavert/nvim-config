-- [[ Auto-commands ]]
-- Basic auto-cmds for QoL improvements

local close_hidden_buf_grp =
    vim.api.nvim_create_augroup("WipeUnnamedBuf", { clear = true })

-- Remove unnamed buf (such as the empty buffer created when Neovim is
-- first opened) when they are hidden if:
--  1. the buffer is not modified
--  2. the buffer type is an empty string (is a file buffer)
vim.api.nvim_create_autocmd("BufHidden", {
    group = close_hidden_buf_grp,
    callback = function(ev)
        local buf_id = ev.buf
        local buf_name = vim.api.nvim_buf_get_name(buf_id)

        -- Skip if has name
        if buf_name ~= "" then
            return
        end

        -- Skip non-normal buffers
        if vim.bo[buf_id].buftype ~= "" then
            return
        end

        -- Skip if modified
        if vim.bo[buf_id].modified then
            return
        end

        -- Delete on next tick after hidden event
        vim.schedule(function()
            -- Check if buffer ID is still valid at this moment
            if vim.api.nvim_buf_is_valid(buf_id) then
                -- Delete buffer
                vim.api.nvim_buf_delete(buf_id, {})
            end
        end)
    end,
})

-- Highlight when yanking (copying) text
--  Try it with `yap` in normal mode
--
-- See `:help vim.hl.on_yank()`
vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "Highlight when yanking (copying) text",
    group = vim.api.nvim_create_augroup(
        "kickstart-highlight-yank",
        { clear = true }
    ),
    callback = function() vim.hl.on_yank() end,
})

local enter_group =
    vim.api.nvim_create_augroup("EnterTermGroup", { clear = true })

-- Always enter insert/terminal mode when opening a new or focusing an existing
-- terminal window.
--
-- See `:help Terminal-mode`
vim.api.nvim_create_autocmd("TermOpen", {
    group = enter_group,
    callback = function(args)
        -- Enter insertmode if:
        -- Current buffer is the same as the event buffer
        -- Current buffer is a regular terminal (not DAP or somethinge else)
        local function term_startinsert(buf)
            local is_current_buf = function()
                return vim.api.nvim_get_current_buf() == buf
            end

            local is_regular_term = function()
                return vim.bo[buf].filetype == "" or not vim.bo[buf].filetype
            end

            if is_current_buf() and is_regular_term() then
                vim.cmd("startinsert")
            end
        end

        vim.schedule(function() term_startinsert(args.buf) end)

        vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter" }, {
            group = enter_group,
            buffer = args.buf,
            callback = function() term_startinsert(args.buf) end,
        })
    end,
})

-- Reload tmux config on save when running inside tmux
if vim.env.TMUX then
    local tmux_conf = nil
    local tmux_conf_d = nil

    if vim.env.TMUX_CONFIG then
        tmux_conf = vim.env.TMUX_CONFIG
        tmux_conf_d = vim.fs.dirname(tmux_conf)
    else
        tmux_conf_d = (
            (vim.env.XDG_CONFIG_HOME or vim.env.HOME .. "/.config") .. "/tmux"
        )

        tmux_conf = tmux_conf_d .. "/tmux.conf"
    end

    assert(
        tmux_conf_d and tmux_conf_d ~= "",
        "Unable to resolve Tmux configuration directory"
    )

    vim.api.nvim_create_autocmd("BufWritePost", {
        group = vim.api.nvim_create_augroup(
            "TmuxReloadOnSave",
            { clear = true }
        ),
        pattern = tmux_conf_d .. "/*",
        callback = function()
            if vim.g.reload_tmux == false then
                return
            end

            vim.system(
                { "tmux", "source-file", tmux_conf },
                { text = true },
                function(obj)
                    vim.schedule(function()
                        if obj.code == 0 then
                            vim.notify(
                                "Tmux config reloaded",
                                vim.log.levels.INFO
                            )
                        else
                            vim.notify(
                                "Tmux reload failed:\n" .. obj.stderr,
                                vim.log.levels.WARN
                            )
                        end
                    end)
                end
            )
        end,
    })
end

-- Below aucmds are inspired from LazyNvim

-- Closes certain non-file buffers on 'q' press if file type matches.
--
-- See `:help FileType`
local close_with_q_group_special =
    vim.api.nvim_create_augroup("close_with_q_nofile", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
    group = close_with_q_group_special,
    pattern = {
        "PlenaryTestPopup",
        "checkhealth",
        "dap-float",
        "gitsigns-blame",
        "help",
        "lspinfo",
        "notify",
        "qf",
        "ExecOut",
        "startuptime",
        "tsplayground",
    },
    callback = function(event)
        vim.bo[event.buf].buflisted = false
        vim.schedule(function()
            vim.keymap.set("n", "q", function()
                vim.cmd("close")
                pcall(vim.api.nvim_buf_delete, event.buf, {})
            end, {
                buffer = event.buf,
                silent = true,
                desc = "Quit",
            })
        end)
    end,
})

-- Closes listed buffers immediately, no questions asked. Helpful for git
-- commit buffers where this is the intended behavior
local close_with_q_group_file =
    vim.api.nvim_create_augroup("close_with_q_always", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
    group = close_with_q_group_file,
    pattern = { "gitcommit", "gitrebase" },
    callback = function(event)
        vim.schedule(function()
            vim.keymap.set("n", "q", function()
                vim.cmd("quit")
                pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
            end, {
                buffer = event.buf,
                silent = true,
                desc = "Quit",
            })
        end)
    end,
})

-- Sync disk modifications
local checktime_group =
    vim.api.nvim_create_augroup("ChecktimeGroup", { clear = true })

local function checktime()
    if vim.bo.buftype == "nofile" then
        return
    end
    if vim.fn.getcmdwintype() ~= "" then
        return
    end

    vim.cmd("checktime")
end

-- Refresh on focus shifts and terminal exits
vim.api.nvim_create_autocmd(
    { "FocusGained", "FocusLost", "TermClose", "TermLeave" },
    {
        group = checktime_group,
        callback = checktime,
    }
)

-- Refresh after closing git commit messages or git rebase todo buffers
vim.api.nvim_create_autocmd("FileType", {
    group = checktime_group,
    pattern = { "gitcommit", "gitrebase" },
    callback = function(event)
        vim.api.nvim_create_autocmd("BufUnload", {
            buffer = event.buf,
            once = true,
            callback = checktime,
        })
    end,
})
