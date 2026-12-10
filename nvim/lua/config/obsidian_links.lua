-- Obsidian [[wikilink]] navigation for markdown buffers under ~/obsidian.
local M = {}

local SKIP = { [".obsidian"] = true, [".git"] = true }

local function vault_root()
  return vim.fn.expand("~/obsidian")
end

--- Resolve a wikilink body (without brackets) to note paths.
--- @param raw string e.g. "Note#Heading|alias" or "Folder/Note"
--- @param vault string absolute vault path
--- @return string[] paths
--- @return string|nil heading
function M.resolve(raw, vault)
  local target = raw:gsub("|.*$", "")
  local heading
  local hash = target:find("#", 1, true)
  if hash then
    heading = target:sub(hash + 1)
    target = target:sub(1, hash - 1)
    if heading == "" then
      heading = nil
    end
  end
  target = vim.trim(target)
  if target == "" then
    local cur = vim.api.nvim_buf_get_name(0)
    return cur ~= "" and { cur } or {}, heading
  end
  target = target:gsub("%.md$", "")

  local want = ("/" .. target .. ".md"):lower()
  local base = ("/" .. vim.fn.fnamemodify(target, ":t") .. ".md"):lower()
  local suffix_hits, base_hits = {}, {}
  vault = vault:gsub("/$", "")
  for name, type_ in
    vim.fs.dir(vault, {
      depth = math.huge,
      skip = function(dir)
        return not SKIP[dir]
      end,
    })
  do
    if type_ == "file" and name:sub(-3) == ".md" then
      local full = ("/" .. name):lower()
      local abs = vault .. "/" .. name
      if full:sub(-#want) == want then
        table.insert(suffix_hits, abs)
      elseif full:sub(-#base) == base then
        table.insert(base_hits, abs)
      end
    end
  end
  table.sort(suffix_hits)
  table.sort(base_hits)
  if #suffix_hits > 0 then
    return suffix_hits, heading
  end
  if target:find("/", 1, true) then
    return base_hits, heading
  end
  return suffix_hits, heading
end

local function link_under_cursor()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local init = 1
  while true do
    local s, e, inner = line:find("%[%[(.-)%]%]", init)
    if not s then
      return nil
    end
    if col >= s and col <= e then
      return inner
    end
    init = e + 1
  end
end

local function open(path, heading)
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  if heading then
    vim.fn.cursor(1, 1)
    local pat = "^#\\+\\s\\+\\V" .. vim.fn.escape(heading, "\\")
    if vim.fn.search(pat, "w") == 0 then
      vim.notify("Heading not found: " .. heading)
    end
  end
end

function M.follow()
  local raw = link_under_cursor()
  if not raw then
    local ok, err = pcall(vim.cmd, "normal! gf")
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR)
    end
    return
  end
  local paths, heading = M.resolve(raw, vault_root())
  if #paths == 0 then
    vim.notify("Note not found: " .. raw)
  elseif #paths == 1 then
    open(paths[1], heading)
  else
    vim.ui.select(paths, {
      prompt = "Multiple notes match:",
      format_item = function(p)
        return (p:gsub("^" .. vim.pesc(vault_root()) .. "/", ""))
      end,
    }, function(choice)
      if choice then
        open(choice, heading)
      end
    end)
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("obsidian_links", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "markdown",
    callback = function(ev)
      local name = vim.api.nvim_buf_get_name(ev.buf)
      if name:sub(1, #vault_root()) == vault_root() then
        vim.keymap.set("n", "gf", M.follow, { buffer = ev.buf, desc = "Follow wikilink" })
        vim.keymap.set("n", "gd", M.follow, { buffer = ev.buf, desc = "Follow wikilink" })
      end
    end,
  })
end

return M
