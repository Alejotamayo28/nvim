-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- ============================================
-- Comando personalizado para listar buffers
-- ============================================

-- Opción 1: Comando simple que lista buffers en la línea de comandos
vim.api.nvim_create_user_command("Buffers", function()
  local buffers = vim.api.nvim_list_bufs()
  local valid_buffers = {}

  for _, buf in ipairs(buffers) do
    if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_is_loaded(buf) then
      local name = vim.api.nvim_buf_get_name(buf)
      local modified = vim.api.nvim_buf_get_option(buf, "modified")
      local buftype = vim.api.nvim_buf_get_option(buf, "buftype")

      -- Solo mostrar buffers que no sean especiales
      if buftype == "" or buftype == "acwrite" then
        local status = modified and "[+] " or "     "
        local display_name = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~")
        table.insert(valid_buffers, string.format("%s%d: %s", status, buf, display_name))
      end
    end
  end

  if #valid_buffers == 0 then
    print("No hay buffers abiertos")
  else
    print("Buffers abiertos:")
    for _, buf_info in ipairs(valid_buffers) do
      print("  " .. buf_info)
    end
  end
end, {
  desc = "Listar todos los buffers abiertos",
})

-- Opción 2: Comando que usa Snacks picker (más visual)
vim.api.nvim_create_user_command("BuffersPicker", function()
  require("snacks.picker").buffers()
end, {
  desc = "Listar buffers con Snacks picker",
})

-- Opción 3: Comando que muestra buffers en una ventana flotante
vim.api.nvim_create_user_command("BuffersFloat", function()
  local buffers = vim.api.nvim_list_bufs()
  local valid_buffers = {}

  for _, buf in ipairs(buffers) do
    if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_is_loaded(buf) then
      local name = vim.api.nvim_buf_get_name(buf)
      local modified = vim.api.nvim_buf_get_option(buf, "modified")
      local buftype = vim.api.nvim_buf_get_option(buf, "buftype")

      if buftype == "" or buftype == "acwrite" then
        local display_name = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~")
        table.insert(valid_buffers, {
          buf = buf,
          name = display_name,
          modified = modified,
        })
      end
    end
  end

  if #valid_buffers == 0 then
    vim.notify("No hay buffers abiertos", vim.log.levels.INFO)
    return
  end

  -- Crear contenido de la ventana flotante
  local lines = {}
  table.insert(lines, "Buffers Abiertos:")
  table.insert(lines, string.rep("=", 50))

  for i, buf_info in ipairs(valid_buffers) do
    local modified_mark = buf_info.modified and "[+] " or "    "
    local current_mark = buf_info.buf == vim.api.nvim_get_current_buf() and "* " or "  "
    table.insert(lines, string.format("%s%s%d: %s", current_mark, modified_mark, i, buf_info.name))
  end

  table.insert(lines, "")
  table.insert(lines, "Presiona <Esc> o <q> para cerrar")

  -- Crear ventana flotante
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  local width = math.min(80, vim.o.columns - 4)
  local height = math.min(#lines, vim.o.lines - 4)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2),
    style = "minimal",
    border = "rounded",
  })

  -- Configurar keymaps para cerrar
  vim.api.nvim_buf_set_keymap(buf, "n", "<Esc>", ":close<CR>", { silent = true })
  vim.api.nvim_buf_set_keymap(buf, "n", "q", ":close<CR>", { silent = true })

  -- Configurar syntax highlighting
  vim.api.nvim_win_set_option(win, "number", false)
  vim.api.nvim_win_set_option(win, "relativenumber", false)
  vim.api.nvim_win_set_option(win, "cursorline", false)
end, {
  desc = "Listar buffers en ventana flotante",
})

-- ============================================
-- Keymaps personalizados para listar buffers
-- ============================================

-- Keymap para el comando con Snacks picker
vim.keymap.set("n", "<leader>bp", ":BuffersPicker<CR>", { desc = "Listar buffers (picker)" })

-- ============================================
-- Keymaps alternativos para navegación de cambios git
-- ============================================

local function sync_git_review_chunk_to_source()
  local patch_buf = vim.api.nvim_get_current_buf()
  local source_win = vim.b[patch_buf].git_review_source_win

  if not source_win or not vim.api.nvim_win_is_valid(source_win) then
    return
  end

  local cursor_line = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(patch_buf, 0, cursor_line, false)
  local hunk_line, new_start

  for i = #lines, 1, -1 do
    local parsed_new_start = lines[i]:match("^@@ %-%d+,?%d* %+(%d+),?%d* @@")
    if parsed_new_start then
      hunk_line = i
      new_start = tonumber(parsed_new_start)
      break
    end
  end

  if not hunk_line or not new_start then
    return
  end

  local target = new_start
  local new_line = new_start

  for i = hunk_line + 1, cursor_line do
    local line = lines[i] or ""
    local prefix = line:sub(1, 1)

    target = new_line

    if prefix == "+" or prefix == " " then
      new_line = new_line + 1
    end
  end

  local source_buf = vim.api.nvim_win_get_buf(source_win)
  target = math.max(1, math.min(target, vim.api.nvim_buf_line_count(source_buf)))

  local current_win = vim.api.nvim_get_current_win()
  vim.api.nvim_set_current_win(source_win)
  pcall(vim.api.nvim_win_set_cursor, source_win, { target, 0 })
  vim.cmd("normal! zz")
  if vim.api.nvim_win_is_valid(current_win) then
    vim.api.nvim_set_current_win(current_win)
  end
end

local function nav_git_change(direction)
  if vim.bo.filetype == "diff" or vim.bo.filetype == "git" then
    local flags = direction == "next" and "W" or "bW"
    local found = vim.fn.search([[\v^@@ ]], flags)
    if found > 0 then
      vim.cmd.normal({ "zz", bang = true })
      sync_git_review_chunk_to_source()
    else
      vim.notify("No more diff chunks", vim.log.levels.INFO)
    end
    return
  end

  if vim.wo.diff then
    local key = direction == "next" and "]c" or "[c"
    vim.cmd.normal({ key, bang = true })
    vim.cmd.normal({ "zz", bang = true })
    return
  end

  require("gitsigns").nav_hunk(direction)
  vim.cmd.normal({ "zz", bang = true })
end

-- Navegación entre cambios (alternativos a ]h y [h)
vim.keymap.set("n", "<leader>gn", function()
  nav_git_change("next")
end, { desc = "Git: Next Change/Hunk" })

vim.keymap.set("n", "<leader>gp", function()
  nav_git_change("prev")
end, { desc = "Git: Prev Change/Hunk" })

local function git_relative_path(cwd, path)
  path = vim.fs.normalize(path)
  cwd = vim.fs.normalize(cwd)

  if vim.fs.relpath then
    local rel = vim.fs.relpath(cwd, path)
    if rel then
      return rel
    end
  end

  if vim.startswith(path, cwd .. "/") then
    return path:sub(#cwd + 2)
  end

  return path
end

local git_diff_review_ns = vim.api.nvim_create_namespace("git-diff-review")

local function apply_github_diff_highlights(buf)
  local dark = vim.o.background == "dark"
  vim.api.nvim_set_hl(0, "GitReviewAdded", {
    fg = dark and "#b7f5c2" or "#116329",
    bg = dark and "#1f3d2a" or "#dafbe1",
  })
  vim.api.nvim_set_hl(0, "GitReviewRemoved", {
    fg = dark and "#ffd7d5" or "#82071e",
    bg = dark and "#4a2528" or "#ffebe9",
  })
  vim.api.nvim_set_hl(0, "GitReviewHunk", {
    fg = dark and "#a5d6ff" or "#0550ae",
    bg = dark and "#1f3148" or "#ddf4ff",
    bold = true,
  })
  vim.api.nvim_set_hl(0, "GitReviewHeader", {
    fg = dark and "#8b949e" or "#57606a",
    italic = true,
  })

  vim.api.nvim_buf_clear_namespace(buf, git_diff_review_ns, 0, -1)

  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  for i, line in ipairs(lines) do
    local group
    if line:match("^%+") and not line:match("^%+%+%+") then
      group = "GitReviewAdded"
    elseif line:match("^%-") and not line:match("^%-%-%-") then
      group = "GitReviewRemoved"
    elseif line:match("^@@") then
      group = "GitReviewHunk"
    elseif
      line:match("^#")
      or line:match("^commit ")
      or line:match("^Author:")
      or line:match("^Date:")
      or line:match("^diff %-%-git")
      or line:match("^index ")
      or line:match("^%+%+%+")
      or line:match("^%-%-%-")
    then
      group = "GitReviewHeader"
    end

    if group then
      vim.api.nvim_buf_set_extmark(buf, git_diff_review_ns, i - 1, 0, {
        line_hl_group = group,
        hl_eol = true,
      })
    end
  end
end

local function open_readonly_vertical_buffer(name, lines, filetype, opts)
  opts = opts or {}
  local buf = vim.api.nvim_create_buf(false, true)
  if not pcall(vim.api.nvim_buf_set_name, buf, name) then
    vim.api.nvim_buf_set_name(buf, name .. ":" .. vim.uv.hrtime())
  end

  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modified = false
  vim.bo[buf].readonly = true
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = filetype
  if opts.source_win then
    vim.b[buf].git_review_source_win = opts.source_win
  end
  apply_github_diff_highlights(buf)

  vim.cmd("rightbelow vsplit")
  local win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(win, buf)

  -- Cleaner review UI for generated git/diff windows.
  vim.wo[win].wrap = false
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"
  vim.wo[win].cursorline = true
  vim.wo[win].foldenable = false

  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true, desc = "Close diff window" })
  vim.keymap.set("n", "]c", function()
    nav_git_change("next")
  end, { buffer = buf, silent = true, desc = "Next diff chunk" })
  vim.keymap.set("n", "[c", function()
    nav_git_change("prev")
  end, { buffer = buf, silent = true, desc = "Previous diff chunk" })
end

-- Ver cambios del archivo actual en una ventana vertical.
vim.keymap.set("n", "<leader>gv", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    vim.notify("Current buffer has no file", vim.log.levels.WARN)
    return
  end

  local git_root = vim.fn.systemlist({ "git", "-C", vim.fn.fnamemodify(file, ":h"), "rev-parse", "--show-toplevel" })[1]
  if vim.v.shell_error ~= 0 or not git_root or git_root == "" then
    vim.notify("Current file is not inside a git repository", vim.log.levels.WARN)
    return
  end

  local relpath = git_relative_path(git_root, file)
  local old_lines = vim.fn.systemlist({ "git", "-C", git_root, "show", "HEAD:" .. relpath })

  -- If the file does not exist in HEAD, compare against an empty file.
  -- This also makes the shortcut work for new/untracked files.
  if vim.v.shell_error ~= 0 then
    old_lines = {}
  end

  -- Use the current buffer contents instead of `git diff`, so unsaved changes
  -- are included too.
  local current_lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local old_text = table.concat(old_lines, "\n") .. "\n"
  local current_text = table.concat(current_lines, "\n") .. "\n"
  local diff = vim.diff(old_text, current_text, { result_type = "unified", ctxlen = 3 })

  if not diff or diff == "" then
    vim.notify("No changes in current file", vim.log.levels.INFO)
    return
  end

  local lines = vim.split(diff, "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines, #lines)
  end

  table.insert(lines, 1, "")
  table.insert(lines, 1, "# Press q to close")
  table.insert(lines, 1, "# " .. relpath .. " — HEAD → current buffer")

  open_readonly_vertical_buffer("git-diff:HEAD:" .. relpath, lines, "diff", {
    source_win = vim.api.nvim_get_current_win(),
  })
end, { desc = "Git: View current file changes" })

local function open_git_log_file_commit_in_vsplit(picker, item, source_win)
  if not item or not item.commit then
    vim.notify("No commit selected", vim.log.levels.WARN)
    return
  end

  local cwd = item.cwd or vim.fn.getcwd()
  local paths = item.files or item.file
  paths = type(paths) == "table" and paths or { paths }

  local relpaths = {}
  for _, path in ipairs(paths) do
    if path and path ~= "" then
      local relpath = git_relative_path(cwd, path)
      if not vim.tbl_contains(relpaths, relpath) then
        table.insert(relpaths, relpath)
      end
    end
  end

  local cmd = { "git", "-C", cwd, "--no-pager", "show", "--no-ext-diff", "--no-color", item.commit }
  if #relpaths > 0 then
    table.insert(cmd, "--")
    vim.list_extend(cmd, relpaths)
  end

  local lines = vim.fn.systemlist(cmd)
  if vim.v.shell_error ~= 0 then
    vim.notify("Could not open commit changes:\n" .. table.concat(lines, "\n"), vim.log.levels.ERROR)
    return
  end

  picker:close()

  local name = string.format("git-show:%s:%s", item.commit:sub(1, 8), relpaths[1] or "commit")
  open_readonly_vertical_buffer(name, lines, "git", { source_win = source_win })
end

vim.keymap.set("n", "<leader>gf", function()
  local source_win = vim.api.nvim_get_current_win()
  require("snacks.picker").git_log_file({
    confirm = function(picker, item)
      open_git_log_file_commit_in_vsplit(picker, item, source_win)
    end,
  })
end, { desc = "Git Current File History (open changes)" })

-- ============================================
-- Blame de la línea actual (popup con autor, fecha, commit, SHA)
-- ============================================
vim.keymap.set("n", "<leader>gi", function()
  require("gitsigns").blame_line({ full = true })
end, { desc = "Git: Blame Line (full info)" })

-- ============================================
-- GitHub Issues (requiere `gh` CLI autenticado)
-- ============================================
vim.keymap.set("n", "<leader>gI", function()
  require("snacks.picker").gh_issue()
end, { desc = "Git: GitHub Issues" })

-- ============================================
-- Desactivar movimiento accidental de líneas
-- ============================================

-- <M-k>/<M-j> (Alt+k / Alt+j) movían la línea actual arriba/abajo
-- en modo normal, insert y visual. Se desactivan para evitar mover líneas
-- por accidente mientras escribes.
for _, mode in ipairs({ "n", "i", "v" }) do
  pcall(vim.keymap.del, mode, "<M-k>")
  pcall(vim.keymap.del, mode, "<M-j>")
end

-- ============================================
-- Nota: Ya tienes estos keymaps por defecto en Omarchy:
-- ============================================
-- Buffers:
--   <leader>,     - Buffers (Snacks picker)
--   <leader>fb    - Buffers (Snacks picker)
--   <leader>fB   - Buffers (all) (Snacks picker)
-- Navegación de cambios git:
--   ]h            - Next Hunk
--   [h            - Prev Hunk
--   ]H            - Last Hunk
--   [H            - First Hunk
-- Ver cambios git:
--   <leader>ghp   - Preview Hunk Inline
--   <leader>ghd   - Diff This
--   <leader>ghD   - Diff This ~
-- Blame:
--   <leader>gi    - Blame Line (full: autor, fecha, commit, SHA)
-- Issues:
--   <leader>gI    - GitHub Issues (requiere `gh` CLI autenticado)
-- ============================================
