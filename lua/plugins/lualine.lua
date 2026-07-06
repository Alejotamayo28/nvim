local function relative_project_file()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    return "[No Name]"
  end

  local root = LazyVim.root({ buf = 0 })
  local relative = vim.fn.fnamemodify(name, ":~:.")
  if root and name:find(root, 1, true) == 1 then
    relative = name:sub(#root + 2)
  end

  if vim.bo.modified then
    relative = relative .. " [+]"
  end

  return relative
end

local function make_statusline_transparent()
  -- This controls the empty part of the statusline after `NORMAL > branch >`.
  -- Without this, Neovim's default StatusLine highlight paints that empty area black.
  for _, group in ipairs({ "StatusLine", "StatusLineNC" }) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
    if ok then
      hl.bg = nil
      vim.api.nvim_set_hl(0, group, hl)
    end
  end
end

return {
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      -- Keep the bottom status bar minimal:
      -- left side shows the current mode, git branch, and project-relative file.
      -- Make the empty part of the statusline transparent, so only mode/branch
      -- have color and the rest blends with the editor background.
      local theme = vim.deepcopy(require("lualine.themes.auto"))
      for _, mode in pairs(theme) do
        if mode.c then
          mode.c.bg = "none"
        end
      end
      opts.options.theme = theme

      opts.sections = {
        lualine_a = { "mode" },
        lualine_b = { "branch" },
        lualine_c = { relative_project_file },
        lualine_x = {},
        lualine_y = {},
        lualine_z = {},
      }

      -- Keep inactive windows empty too, so they don't show file/path info.
      opts.inactive_sections = {
        lualine_a = {},
        lualine_b = {},
        lualine_c = {},
        lualine_x = {},
        lualine_y = {},
        lualine_z = {},
      }

      -- Disable lualine extensions so NeoTree/Lazy/etc don't add extra status info.
      opts.extensions = {}
    end,
    config = function(_, opts)
      require("lualine").setup(opts)
      make_statusline_transparent()

      -- Re-apply after colorscheme changes, because colorschemes often reset StatusLine.
      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = function()
          vim.schedule(make_statusline_transparent)
        end,
      })
    end,
  },
}
