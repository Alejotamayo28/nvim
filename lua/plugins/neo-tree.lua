return {
  "nvim-neo-tree/neo-tree.nvim",
  keys = {
    {
      "<leader>fe",
      function()
        -- Open/focus NeoTree at the project root. Do not toggle it closed
        -- when it is already open.
        require("neo-tree.command").execute({ action = "focus", dir = LazyVim.root() })
      end,
      desc = "Explorer NeoTree (Root Dir)",
    },
    {
      "<leader>fE",
      function()
        -- Open/focus NeoTree at the current working directory. Do not toggle
        -- it closed when it is already open.
        require("neo-tree.command").execute({ action = "focus", dir = vim.uv.cwd() })
      end,
      desc = "Explorer NeoTree (cwd)",
    },
    { "<leader>e", "<leader>fe", desc = "Explorer NeoTree (Root Dir)", remap = true },
    { "<leader>E", "<leader>fE", desc = "Explorer NeoTree (cwd)", remap = true },
  },
  opts = {
    window = {
      auto_expand_width = true,
    },
  },
}
