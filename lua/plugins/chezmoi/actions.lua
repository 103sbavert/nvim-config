local M = {}

local shared = require("plugins.chezmoi.utils")
local apply_cmd = require("plugins.chezmoi.apply_utils")
local edit_cmd = require("plugins.chezmoi.edit_utils")

--- Applies a file to its chezmoi target, with progress, exit inhibition and
--- notifications. Resolves whether the path is a source file unless told.
--- @param file string? Defaults to the current buffer's file.
--- @param opts? { quiet?: boolean, is_src?: boolean }
function M.apply(file, opts)
    opts = opts or {}
    file = file or vim.api.nvim_buf_get_name(0)

    local UI = require("plugins.chezmoi.ui")
    if type(file) ~= "string" or file == "" then
        UI.notify_err("Filenames must be string")
        return
    end

    local UT = require("config.utils")
    local progress = UT.progress("Applying...", { title = "Chezmoi" })

    UT.async_run(function()
        local is_src = opts.is_src

        if is_src == nil then
            progress:step("Checking file...")
            is_src = shared.is_src_file_async(file)
            progress:step("Applying...")
        end

        --- @type table?
        local res = UT.await(function(cb) apply_cmd.apply(file, is_src, cb) end)
        progress:finish()

        if not opts.quiet then
            UI.notify_result(res, "Applied changes to target")
        end
    end, { error_title = "Chezmoi" })
end

--- Opens the chezmoi source file for a target, with progress and notifications.
--- @param file string? Defaults to the current buffer's file.
function M.edit(file)
    file = file or vim.api.nvim_buf_get_name(0)

    local UI = require("plugins.chezmoi.ui")
    if type(file) ~= "string" or file == "" then
        UI.notify_err("Filenames must be string")
        return
    end

    local UT = require("config.utils")
    local progress = UT.progress("Looking for source...", { title = "Chezmoi" })

    edit_cmd.edit(file, function(res)
        progress:finish()
        UI.notify_result(res, "Opened source file")
    end)
end

return M
