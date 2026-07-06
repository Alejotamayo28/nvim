return {
  "mfussenegger/nvim-jdtls",
  opts = function(_, opts)
    -- Desactivar scan de main classes para mejorar rendimiento
    -- No se usa debugging desde Neovim (solo System.out.println)
    opts.dap_main = false
    return opts
  end,
}
