--- @type LazySpec
return {
    "NeogitOrg/neogit",
    dependencies = {
        "m00qek/baleia.nvim",
        "folke/snacks.nvim",
    },
    cmd = "Neogit",
    --- @module "neogit"
    --- @type NeogitConfig
    opts = {
        disable_insert_on_commit = true,
        graph_style = "kitty",
        remember_settings = false,
        process_spinner = true,
        integrations = {
            snacks = true,
        },
    },
}
