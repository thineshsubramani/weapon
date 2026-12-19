-- The debugger and Go adapter load together on the first debug command.
return {
  {
    "leoluz/nvim-dap-go",
    dependencies = { "mfussenegger/nvim-dap" },
    config = function() require("dap-go").setup() end,
    keys = {
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
      { "<leader>dc", function() require("dap").continue() end, desc = "Start or continue" },
      { "<leader>do", function() require("dap").step_over() end, desc = "Step over" },
      { "<leader>di", function() require("dap").step_into() end, desc = "Step into" },
      { "<leader>dus", function()
        local widgets = require "dap.ui.widgets"
        widgets.sidebar(widgets.scopes).open()
      end, desc = "Open scopes" },
      { "<leader>dgt", function() require("dap-go").debug_test() end, desc = "Debug Go test" },
      { "<leader>dgl", function() require("dap-go").debug_last_test() end, desc = "Debug last Go test" },
    },
  },
}
