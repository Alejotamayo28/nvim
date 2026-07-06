-- Atajo personalizado para ejecutar solo la query bajo el cursor
vim.keymap.set("n", "<leader>S", ":.DB<CR>", { buffer = true, desc = "Execute SQL query under cursor" })

return {}