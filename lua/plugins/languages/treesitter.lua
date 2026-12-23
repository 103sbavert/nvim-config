--- @type LazySpec
return {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    dependencies = {
        "williamboman/mason.nvim",
    },
    init = function() MasonInstall({ "tree-sitter-cli" }) end,
    -- VeryLazy covers buffers that get a filetype without a file read
    event = { "BufReadPre", "BufNewFile", "VeryLazy" },
    config = function()
        --- @module "nvim-treesitter"
        local treesitter = require("nvim-treesitter")

        treesitter.setup()
        treesitter.install({
            "bash",
            "regex",
            "c",
            "zsh",
            "go",
            "diff",
            "yaml",
            "toml",
            "json",
            "html",
            "lua",
            "luadoc",
            "markdown",
            "markdown_inline",
            "query",
            "vim",
            "vimdoc",
        })

        -- Also runs after an async parser install, when buf may be gone or
        -- no longer current
        local function treesitter_try_attach(buf, language)
            if not vim.api.nvim_buf_is_valid(buf) then
                return
            end

            if not vim.treesitter.language.add(language) then
                return
            end

            vim.treesitter.start(buf, language)

            local has_indent_query = vim.treesitter.query.get(
                language,
                "indents"
            ) ~= nil

            if has_indent_query then
                vim.bo[buf].indentexpr =
                    "v:lua.require'nvim-treesitter'.indentexpr()"
            end
        end

        local available_parsers = treesitter.get_available()
        local installed_parsers = treesitter.get_installed("parsers")

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup(
                "TreesitterAttach",
                { clear = true }
            ),
            callback = function(args)
                local buf, filetype = args.buf, args.match

                local language = vim.treesitter.language.get_lang(filetype)
                if not language then
                    return
                end

                if vim.tbl_contains(installed_parsers, language) then
                    treesitter_try_attach(buf, language)
                elseif vim.tbl_contains(available_parsers, language) then
                    treesitter.install(language):await(function()
                        table.insert(installed_parsers, language)
                        treesitter_try_attach(buf, language)
                    end)
                else
                    treesitter_try_attach(buf, language)
                end
            end,
        })
    end,
}
