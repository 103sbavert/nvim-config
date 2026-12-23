---
--- Because most plugins are hosted on GitHub, you can use the helper
--- function to have less repetition in the following sections.
--- @param repo string
--- @return string
function _G.gh(repo) return "https://github.com/" .. repo end

-- [[ Basic Tweaks ]]
-- Quality of life tweaks that change default Vim behavior to be inline with
-- how humans use their PCs while staying out of the way
--  These modify default Vim behavior by setting or changing built-in Vim
--  options or update environment or global lua variables used by other modules
--  or commands
--
-- See `:help options`
-- See `:help internal-variables`
-- See `:help vim.o`
do
    -- Enable faster startup by caching compiled Lua modules
    vim.loader.enable()

    -- Use interactive login shell with `:!` (my .zshrc skips interactive
    -- plugins when no stdin is present)
    -- See `:help 'shellcmdflag'`
    -- See `:!man zsh`
    local cmdline_zsh = vim.env.ZDOTDIR
        and vim.fs.joinpath(vim.env.ZDOTDIR, "cmdline.zsh")
    if cmdline_zsh and vim.uv.fs_stat(cmdline_zsh) then
        -- The flag is a zsh script, so 'shell' must be zsh whatever $SHELL is
        vim.o.shell = "zsh"
        vim.o.shellcmdflag = cmdline_zsh
    end

    -- Set <space> as the leader key
    --
    -- See `:help mapleader`
    --  NOTE: Must happen before plugins are loaded (otherwise wrong leader will be used)
    vim.g.mapleader = " "
    vim.g.maplocalleader = " "

    -- Used by lazydev config in module "plugins.languages.lsp"
    vim.g.lazy_lua_ls = true
    -- Set to true if you have a Nerd Font installed and selected in the terminal
    vim.g.have_nerd_font = true

    -- Used by markdonw ftplugin for pandoc compilation
    vim.g.pandoc_pdf_engine = "typst"
    vim.g.pandoc_md_flavor = "gfm"

    -- Make line numbers default
    vim.o.number = true

    -- Tab size
    vim.o.shiftwidth = 4
    vim.o.tabstop = 4

    -- Enable relative line numbers
    vim.o.relativenumber = true

    -- Enable mouse mode, can be useful for resizing splits for example!
    vim.o.mouse = "a"

    -- Don't show the mode, since it's already in the status line
    vim.o.showmode = false

    -- Sync clipboard between OS and Neovim.
    --  Scheduled to the first event-loop tick because it can increase
    --  startup-time.
    --  Remove this option if you want your OS clipboard to remain independent.
    --
    -- See `:help 'clipboard'`
    vim.schedule(function() vim.go.clipboard = "unnamedplus" end)

    -- Pick the right tool for clipbard operations
    --  Use OSC52 if in an SSH connection, unless its SSH over Tmux, in which
    --  case use 'tmux'. All other cases are handled by Neovim's internals.
    if vim.env.SSH_CONNECTION then
        vim.g.clipboard = vim.env.TMUX and "tmux" or "osc52"
    end

    -- Enable break indent
    vim.o.breakindent = true

    -- Case-insensitive searching UNLESS \C or one or more capital letters in
    -- the search term
    vim.o.ignorecase = true
    vim.o.smartcase = true

    -- Keep signcolumn on by default
    vim.o.signcolumn = "yes"

    -- Decrease update time
    vim.o.updatetime = 300

    -- Decrease mapped sequence wait time
    vim.o.timeoutlen = 300

    -- Configure how new splits should be opened
    vim.o.splitright = true
    vim.o.splitbelow = true

    -- Enable spell check for camelCase words
    vim.o.spelloptions = "camel"

    -- Sets how Neovim will display certain whitespace characters in the
    -- editor.
    --
    -- See `:help 'list'`
    -- See `:help 'listchars'`
    vim.o.list = true

    -- `vim.opt` provides an interface for conveniently interacting with
    -- `vim.o` tables.
    --
    -- See `:help vim.opt`
    vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

    -- Preview substitutions live, as you type!
    vim.o.inccommand = "split"

    -- Show which line your cursor is on
    vim.o.cursorline = true

    -- If performing an operation that would fail due to unsaved changes in the
    -- buffer (like `:q`), instead raise a dialog asking if you wish to save
    -- the current file(s)
    --
    -- See `:help 'confirm'`
    vim.o.confirm = true

    -- Keep undo history in memory only: it is lost when the buffer is unloaded
    vim.o.undofile = false

    -- Number of lines below and above the cursor to always keep in view when
    -- scrolling
    vim.o.scrolloff = 4

    -- Don't wrap the text
    vim.o.wrap = false

    -- Cosmetic diagnostic configuration
    vim.diagnostic.config({
        virtual_text = false,
        signs = {
            text = require("config.utils").lsp_diagnostic_glyphs[vim.g.have_nerd_font],
        },
        severity_sort = true,
    })

    -- Set $EDITOR and $GIT_EDITOR to allow external commands launched from
    -- within Neovim to use the running Neovim instance instead of opening
    -- nested instances
    --
    -- See `:help vim.env`
    if vim.fn.executable("nvr") == 1 then
        -- Callers ($EDITOR semantics: crontab -e, sudoedit, chezmoi edit) act
        -- on the file once the editor returns, so wait until the buffer is
        -- closed; bufhidden=wipe makes `:q`/`:wq` close it
        local visual_cmd =
            "nvr --remote-tab-wait-silent +'setlocal bufhidden=wipe'"
        local editor_cmd =
            "nvr --remote-wait-silent -cc 'vsplit' +'setlocal bufhidden=wipe'"
        local git_editor =
            "nvr --remote-tab-wait-silent +'setlocal bufhidden=wipe'"

        vim.env.VISUAL = visual_cmd
        vim.env.EDITOR = editor_cmd
        vim.env.GIT_EDITOR = git_editor
    end

    -- Register custom file types handled by some plugins
    vim.filetype.add({
        pattern = {
            [".*%.gitlab%-ci.*%.ya?ml"] = "yaml.gitlab",
            [".*%.tmpl"] = "gotmpl",
        },
    })

    -- Disable '[[/]]' mappings from runtime's go ftplugin
    --
    -- See: $VIMRUNTIME/ftplugin/go.vim
    vim.g.no_go_maps = 1
end

require("config.autocmds")
require("config.commands")
require("config.flash")
require("config.theme")
require("config.keys")
require("config.su")
require("config.lazy_nvim")
