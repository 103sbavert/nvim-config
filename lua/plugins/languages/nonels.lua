local mason_tools = {
    "shfmt",
    "prettier",
    "eslint_d",
    "markdownlint",
    "isort",
    "goimports",
    "gofumpt",
    "stylua",
    "golangci-lint",
    "gitlint",
}

--- @type LazySpec
return {
    "nvimtools/none-ls.nvim",
    dependencies = {
        "nvim-lua/plenary.nvim",
        "williamboman/mason.nvim",
        "nvimtools/none-ls-extras.nvim",
    },
    init = function() MasonInstall(mason_tools) end,
    event = { "BufReadPost", "BufNewFile" },
    config = function()
        local null_ls = require("null-ls")
        local b = null_ls.builtins
        local formatting = require("plugins.languages.internal.formatting")
        local shuck = require("plugins.languages.internal.shuck")

        local eslint_diagnostics = require("none-ls.diagnostics.eslint_d")

        local h = require("null-ls.helpers")
        local FORMATTING = require("null-ls.methods").internal.FORMATTING

        local shuck_format = h.make_builtin({
            name = "shuck_format",
            meta = {
                url = "https://github.com/ewhauser/shuck",
                description = "Shell formatter with per-buffer indent from formatting.get_indent.",
            },
            method = FORMATTING,
            filetypes = shuck.filetypes,
            generator_opts = {
                command = "shuck",
                args = shuck.format_args,
                to_stdin = true,
            },
            factory = h.formatter_factory,
        })

        local sources = {
            b.formatting.prettier.with({
                filetypes = {
                    "javascript",
                    "typescript",
                    "javascriptreact",
                    "typescriptreact",
                    "json",
                    "jsonc",
                    "css",
                    "graphql",
                    "markdown",
                    "yaml",
                },
                extra_args = function(ctx)
                    return {
                        "--tab-width",
                        tostring(formatting.get_indent(ctx.bufnr)),
                    }
                end,
            }),

            b.diagnostics.golangci_lint.with({
                extra_args = {
                    "--enable=nakedret,nonamedreturns",
                },
            }),

            -- b.diagnostics.gitlint,
            b.diagnostics.gitlint.with({
                extra_args = {
                    "--ignore",
                    "body-max-line-length,body-is-missing",
                },
            }),

            b.formatting.isort,
            b.formatting.stylua,
            b.formatting.goimports,
            b.formatting.gofumpt,
            b.diagnostics.markdownlint,

            eslint_diagnostics,
            shuck_format,
        }

        null_ls.setup({
            update_in_insert = true,
            sources = sources,
        })
    end,
}
