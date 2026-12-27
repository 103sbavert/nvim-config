local utils = require("config.utils")

if vim.fn.executable("sudo") == 0 then
    vim.notify(
        "'sudo' executable not found on PATH, privileged writes are not possible for readonly files"
    )

    return
end

local group = vim.api.nvim_create_augroup("SudoWritePlugin", { clear = true })

local function notify(msg, level) vim.notify(msg, level, { title = "Sudo" }) end

--- @param path string
--- @return boolean
local function is_writable(path)
    if vim.uv.fs_stat(path) then
        return vim.uv.fs_access(path, "W") == true
    end
    return vim.uv.fs_access(vim.fs.dirname(path), "W") == true
end

--- Writes buf to path with Nvim's own writer, so 'fileformat',
--- 'fileencoding', 'bomb' and 'fixendofline' apply as for a normal write.
--- @param buf integer
--- @param path string
--- @param bang boolean
--- @return string? err
local function write_buffer(buf, path, bang)
    local cmd = ("noautocmd keepalt silent write%s %s"):format(
        bang and "!" or "",
        vim.fn.fnameescape(path)
    )
    local ok, err = pcall(
        vim.api.nvim_buf_call,
        buf,
        function() vim.cmd(cmd) end
    )
    return not ok and tostring(err) or nil
end

--- Synchronous, so `:wq` only quits after the file is written.
--- @param buf integer
--- @param target string
--- @return "ok"|"cancel"|"error" status
--- @return string? msg
local function save(buf, target)
    -- Inside Nvim's private (0700) temp dir
    local temp_path = vim.fn.tempname()

    local write_err = write_buffer(buf, temp_path, true)
    if write_err then
        return "error", "Sudo write failed: " .. write_err
    end

    local pass = vim.fn.inputsecret(
        "Enter password to save " .. vim.fn.fnamemodify(target, ":t") .. ": "
    )
    if pass == "" then
        vim.uv.fs_unlink(temp_path)
        return "cancel"
    end

    local obj = vim.system(
        { "sudo", "-k", "-S", "cp", "-f", temp_path, target },
        { stdin = pass .. "\n", text = true }
    ):wait()
    vim.uv.fs_unlink(temp_path)

    if obj.code ~= 0 then
        return "error",
            "Sudo write failed, buffer still modified; :w to retry.\n"
                .. vim.trim(obj.stderr or "")
    end

    return "ok"
end

--- BufWriteCmd handler. <amatch> is the file being written, which differs from
--- the buffer's file for `:w {file}`.
--- @param args vim.api.keyset.create_autocmd.callback_args
local function write_cmd(args)
    local buf = args.buf
    local target = vim.fn.fnamemodify(args.match, ":p")
    local is_buf_file = target == utils.get_current_file({ buf = buf })

    if is_writable(target) then
        local err = write_buffer(buf, target, vim.v.cmdbang == 1)
        if err then
            notify(err, vim.log.levels.ERROR)
        elseif is_buf_file then
            vim.bo[buf].modified = false
        end
        return
    end

    local status, msg = save(buf, target)

    if status == "ok" then
        -- `:w {file}` leaves the buffer's own file modified (`:help cpo-+`)
        if is_buf_file then
            vim.bo[buf].readonly = false
            vim.bo[buf].modified = false
        end

        notify("Successfully saved " .. target, vim.log.levels.INFO)
    elseif status == "cancel" then
        notify(
            "Operation cancelled. No password provided.",
            vim.log.levels.WARN
        )
    else
        notify(msg, vim.log.levels.ERROR)
    end
end

--- @return boolean 'true' if BufWriteCmd was overridden for any buffer, false otherwise
local function config_su_mode(buf)
    if vim.bo[buf].buftype ~= "" then
        return false
    end

    if vim.b[buf].su_active then
        return false
    end

    local real_path = utils.get_current_file({ buf = buf })
    if not real_path or vim.uv.fs_access(real_path, "W") then
        return false
    end

    vim.b[buf].su_active = true

    vim.api.nvim_clear_autocmds({ group = group, buf = buf }) -- clear old BufWriteCmds (in case `BufReadPost` is invoked a second time)
    vim.api.nvim_create_autocmd("BufWriteCmd", {
        group = group,
        buf = buf,
        callback = write_cmd,
    })

    return true
end

vim.api.nvim_create_autocmd({ "BufReadPost" }, {
    group = group,
    callback = function(args) config_su_mode(args.buf) end,
})

local function is_readonly_existing_file(arg)
    if
        type(arg) ~= "string"
        or arg == ""
        or arg:sub(1, 1) == "-"
        or arg:sub(1, 1) == "+"
    then
        return false
    end

    local path = vim.fn.fnamemodify(arg, ":p")
    return vim.uv.fs_stat(path) ~= nil and not vim.uv.fs_access(path, "W")
end

local function has_readonly_arg()
    local argv = vim.fn.argv()
    local args = type(argv) == "table" and argv
        or (type(argv) == "string" and argv ~= "" and { argv } or {})

    for _, arg in ipairs(args) do
        if is_readonly_existing_file(arg) then
            return true
        end
    end

    return false
end

vim.g.su_session = has_readonly_arg()
