local function get_buf_path()
    return vim.fs.normalize(vim.api.nvim_buf_get_name(0))
end

local function to_location_ref(line1, line2)
    if line1 == line2 then
        return string.format("%s:%d", get_buf_path(), line1)
    end
    return string.format("%s:%d-%d", get_buf_path(), line1, line2)
end

--- @param ref string location of the codeblock in `filepath:line_start-line_end` or `filepath:lineno` format
--- @param text string codeblock to wrap in backticks
local function to_codeblock(ref, text)
    local trim_text = vim.trim(text)
    local block_start = "```" .. vim.bo.filetype
    local block_end = "```"
    return table.concat({ ref, block_start, trim_text, block_end }, "\n")
end

local copy_modes = { selection = "visual", line = "normal" }

local copy_args = {
    ["path"] = get_buf_path,
    ["tabcd"] = function() return vim.fn.getcwd(-1, 0) end,
    ["wincd"] = function() return vim.fn.getcwd(0, 0) end,
    ["text"] = function()
        return to_codeblock(
            get_buf_path(),
            table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
        )
    end,
    ["selection"] = function(args)
        local lines = vim.fn.getregion(
            vim.fn.getpos("'<"),
            vim.fn.getpos("'>"),
            { type = vim.fn.visualmode() }
        )
        return to_codeblock(
            to_location_ref(args.line1, args.line2),
            table.concat(lines, "\n")
        )
    end,
    ["line"] = function(args)
        return to_codeblock(
            to_location_ref(args.line1, args.line1),
            vim.api.nvim_get_current_line()
        )
    end,
}

-- [[ User commands ]]
-- Custom commands that do not utilize any external libraries or plugins

-- Copy the current buffer's absolute path to the system clipboard through the
-- configured clipboard provider.
--
-- See `:help provider`
vim.api.nvim_create_user_command("Bcp", function(args)
    local in_visual = args.range > 0
    local target = args.fargs[1] or in_visual and "selection" or "path"
    local mode = copy_modes[target]

    if
        (mode == "visual" and not in_visual) or (mode == "normal" and in_visual)
    then
        vim.notify(
            string.format("Copy: %s requires %s mode", target, mode),
            vim.log.levels.WARN
        )
        return
    end

    local get_text = copy_args[target]
    assert(
        get_text ~= nil and type(get_text) == "function",
        string.format("Copy: Invalid argument type %s", target)
    )

    local res = get_text(args)
    if res == "" then
        local err = string.format("Copy: %s is empty or not present", target)
        vim.notify(err, vim.log.levels.WARN)
        return
    end

    assert(vim.fn.setreg("+", res) == 0, "Copy: Unable to copy to register '+'")

    local lines = select(2, res:gsub("\n", "")) + 1
    local msg
    if lines == 1 then
        local char_count = vim.fn.strchars(res)
        msg = string.format(
            "Copied: %s",
            char_count < 30 and res or tostring(char_count) .. " chars"
        )
    else
        msg = string.format("Copied: %d lines", lines)
    end
    vim.notify(msg, vim.log.levels.INFO)
end, {
    nargs = "?",
    range = true,
    desc = "Copy buffer content, path, cwd, line or visual selection",
    complete = function(arglead)
        local keys = vim.tbl_keys(copy_args)
        table.sort(keys)
        return vim.tbl_filter(
            function(key) return vim.startswith(key, arglead) end,
            keys
        )
    end,
})

local SGR_RESET = "\27[0m"
local SGR_RED = "\27[31m"
local SGR_BLUE = "\27[34m"
local SGR_GREY = "\27[90m"

--- Header and footer of an X run; the prompt takes the command, the exit line
--- takes the exit status.
local EXEC_PROMPT_FMT = table.concat({
    SGR_RED,
    "$",
    SGR_RESET,
    " ",
    SGR_BLUE,
    "%s",
    SGR_RESET,
    "\n\n",
})
local EXEC_EXIT_FMT = "\n" .. SGR_GREY .. "[exit %d]" .. SGR_RESET .. "\n"

--- Output is rendered by a libvterm instance opened on the buffer, so ANSI and
--- truecolor sequences from the child are interpreted instead of stored raw.
--- @param cmd_str string command run in the terminal to format using $ <cmd>
--- @return integer `buffer number` of the opened buffer
--- @return integer `window id` of the window showing the buffer
--- @return integer? `channel id` of the opened channel, nil if channel could not be opened
local function setup_exec_window(cmd_str)
    local buf = vim.api.nvim_create_buf(true, true)
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].filetype = "ExecOut"

    -- Unique, so the same command can run in several windows
    local base_name = ("%s: $ %s"):format(vim.o.shell, cmd_str)
    local name, n = base_name, 1
    while vim.fn.bufexists(name) == 1 do
        n = n + 1
        name = ("%s (%d)"):format(base_name, n)
    end
    vim.api.nvim_buf_set_name(buf, name)

    -- The terminal inherits the window size, so it must be displayed first.
    local win = vim.api.nvim_open_win(buf, true, { split = "below" })
    local chan = vim.api.nvim_open_term(buf, {})
    if chan == 0 then
        return buf, win, nil
    end

    vim.api.nvim_chan_send(chan, EXEC_PROMPT_FMT:format(cmd_str))

    return buf, win, chan
end

vim.api.nvim_create_user_command("X", function(opts)
    -- Expand the whole string: per-argument expansion loses quoted whitespace
    local arg_str = vim.fn.expandcmd(opts.args)

    local buf, win, chan = setup_exec_window(arg_str)
    if not chan then
        vim.notify("X: could not open terminal buffer", vim.log.levels.ERROR)
        return
    end

    local function feed(data)
        if vim.api.nvim_buf_is_valid(buf) then
            pcall(vim.api.nvim_chan_send, chan, data)
        end
    end

    -- A pty makes the child detect a terminal (colors, progress bars); pagers
    -- would wait for input that never comes
    local job = vim.fn.jobstart({ vim.o.shell, vim.o.shellcmdflag, arg_str }, {
        pty = true,
        width = vim.api.nvim_win_get_width(win),
        height = vim.api.nvim_win_get_height(win),
        env = { PAGER = "cat", GIT_PAGER = "cat" },
        on_stdout = function(_, data) feed(table.concat(data, "\n")) end,
        on_exit = function(_, code) feed(EXEC_EXIT_FMT:format(code)) end,
    })

    if job <= 0 then
        feed("X: could not start " .. vim.o.shell .. "\n")
        return
    end

    vim.api.nvim_create_autocmd("BufWipeout", {
        buffer = buf,
        once = true,
        callback = function() vim.fn.jobstop(job) end,
    })
end, {
    nargs = "+",
    complete = "shellcmd",
    desc = "Runs vim.o.shell in an async environment",
})

-- [[ Lua REPL ]]
-- Prompt-buffer where each submitted line is run with `:lua`.
local REPL_PROMPT = ": " -- Nerd Font glyph `nf-seti-lua`
local repl_ns = vim.api.nvim_create_namespace("LuaRepl")
local repl_buf

--- @param src string
--- @return string
local function repl_source(src)
    if loadstring("return " .. src) then
        return ("do local function show(...) for i = 1, select('#', ...) do print(vim.inspect((select(i, ...)))) end end show((function() return %s end)()) end"):format(
            src
        )
    end
    return src
end

--- @param src string
--- @return string[]
local function repl_run(src)
    local ok, result =
        pcall(vim.api.nvim_exec2, "lua " .. repl_source(src), { output = true })

    local text = ok and result.output or tostring(result)
    local lines = vim.split(text, "\n", { plain = true, trimempty = true })
    return vim.tbl_map(function(line) return "-- " .. line end, lines)
end

local function create_lua_repl()
    local buf = vim.api.nvim_create_buf(false, true)
    local buf_path = vim.fs.joinpath(vim.fn.stdpath("config"), "LuaRepl.lua")

    vim.api.nvim_buf_set_name(buf, buf_path)
    vim.bo[buf].buftype = "prompt"
    vim.bo[buf].bufhidden = "hide"
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = "lua"
    vim.b[buf].completion = true

    local function mark_prompt()
        vim.api.nvim_buf_clear_namespace(buf, repl_ns, 0, -1)
        vim.api.nvim_buf_set_extmark(
            buf,
            repl_ns,
            vim.api.nvim_buf_line_count(buf) - 1,
            0,
            {
                virt_text = { { REPL_PROMPT, "Comment" } },
                virt_text_pos = "inline",
                right_gravity = false,
            }
        )
    end

    vim.fn.prompt_setprompt(buf, "")
    vim.fn.prompt_setcallback(buf, function(input)
        if vim.trim(input) ~= "" then
            vim.api.nvim_buf_set_lines(buf, -2, -2, false, repl_run(input))
        end
        vim.schedule(mark_prompt)
    end)
    mark_prompt()

    -- The lua_ls config comes from nvim-lspconfig, which loads on file reads.
    -- Completion is optional: a failed start must not lose the (already named)
    -- buffer, or the next :LuaRepl hits E95.
    local ok, err = pcall(function()
        require("lazy").load({ plugins = { "nvim-lspconfig" } })
        if vim.lsp.config.lua_ls then
            vim.lsp.start(
                vim.tbl_extend(
                    "force",
                    vim.lsp.config.lua_ls,
                    { root_dir = vim.fn.stdpath("config") }
                ),
                { bufnr = buf }
            )
        end
    end)
    if not ok then
        vim.notify(
            "LuaRepl: lua_ls not started: " .. tostring(err),
            vim.log.levels.WARN
        )
    end

    return buf
end

vim.api.nvim_create_user_command("LuaRepl", function()
    if not (repl_buf and vim.api.nvim_buf_is_valid(repl_buf)) then
        repl_buf = create_lua_repl()
    end

    local win = vim.fn.bufwinid(repl_buf)
    if win ~= -1 then
        vim.api.nvim_set_current_win(win)
    else
        vim.cmd("botright split")
        vim.api.nvim_win_set_buf(0, repl_buf)
    end
    vim.cmd("startinsert!")
end, { desc = "Open a Lua REPL prompt-buffer (runs input via :lua)" })
