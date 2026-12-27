-- Keep Sheet independent of the Go CLI. Lazy loads it on the first key or command.
return {
  {
    "thineshsubramani/cheatsheet",
    main = "sheet",
    cmd = {
      "Sheet", "SheetFloat", "SheetRight", "SheetLeft", "SheetFocus",
      "SheetToggleFloat", "SheetToggleSidebar", "SheetColor", "SheetLimit", "SheetSuggestions", "SheetTheme",
    },
    keys = {
      { "<M-f>", "<cmd>SheetToggleSidebar<cr>", mode = { "n", "i" }, desc = "Sheet sidebar" },
      { "<M-m>", "<cmd>SheetToggleFloat<cr>", mode = { "n", "i" }, desc = "Sheet float" },
    },
    init = function()
      vim.api.nvim_create_user_command("SheetUpdate", function()
        if require("weapon.platform").container then
          vim.notify("Offline Weapon image. Pull the latest Weapon pins and rebuild the image.", vim.log.levels.INFO)
          return
        end
        vim.cmd "Lazy update cheatsheet"
      end, { desc = "Update only Sheet and its bundled reference data" })
    end,
    opts = {
      layout = "sidebar",
      side = "right",
      width = 35,
      cards = true,
      max_cards = 3,
      suggestions = "fill",
      color = true,
      theme = "glacier",
      blend = 16,
    },
  },
}
