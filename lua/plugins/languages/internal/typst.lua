local M = {}

--- @param _ lsp.InitializeParams
--- @param config vim.lsp.ClientConfig
local function before_init(_, config)
    -- root_dir is nil for files outside a project
    local dirs = { vim.fn.getcwd() }
    if config.root_dir then
        table.insert(dirs, 1, config.root_dir)
    end

    local font_paths = require("config.utils").get_env_paths(
        dirs,
        ".typstrc",
        "TYPST_FONT_PATHS"
    )

    if font_paths then
        config.settings = config.settings or {}
        config.settings.fontPaths = font_paths
    end
end

--- @type vim.lsp.Config
M.lsp_config = {
    settings = {
        formatterMode = "typstyle",
        semanticTokens = "enable",
    },
    before_init = before_init,
}

return M
