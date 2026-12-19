-- Auto-detect the Python type checker from the project's own config.
-- Exactly one type checker attaches per project; the first match wins:
--   basedpyright  when [tool.basedpyright] is set
--   pyright       when [tool.pyright] or pyrightconfig.json is set
--   pyrefly       when [tool.pyrefly] or pyrefly.toml is set
--   ty            when [tool.ty] or ty.toml is set
--   basedpyright  otherwise (default)
-- Ruff attaches as a supplementary linter/formatter alongside whichever one wins.

local function has_section(root, section)
  local f = io.open(vim.fs.joinpath(root, "pyproject.toml"))
  if not f then
    return false
  end
  local content = f:read("*a")
  f:close()
  -- Match "[tool.ty]" and its subtables like "[tool.ty.src]"; dots are escaped so they match literally
  return content:find("%[" .. section:gsub("%.", "%%.") .. "[%]%.]") ~= nil
end

local function has_file(root, name)
  return vim.uv.fs_stat(vim.fs.joinpath(root, name)) ~= nil
end

local function checker(root)
  if has_section(root, "tool.basedpyright") then
    return "basedpyright"
  elseif has_section(root, "tool.pyright") or has_file(root, "pyrightconfig.json") then
    return "pyright"
  elseif has_section(root, "tool.pyrefly") or has_file(root, "pyrefly.toml") then
    return "pyrefly"
  elseif has_section(root, "tool.ty") or has_file(root, "ty.toml") then
    return "ty"
  end
  return "basedpyright"
end

local root_markers = { "pyproject.toml", "pyrightconfig.json", "pyrefly.toml", "ty.toml", ".git" }

-- Config goes through vim.lsp.config(): vim.lsp.enable()'s second argument is a boolean, not a config.
-- root_dir receives (bufnr, on_dir) and must call on_dir(root); a returned value is ignored.
local function configure(name, keep)
  vim.lsp.config(name, {
    root_dir = function(bufnr, on_dir)
      local root = vim.fs.root(bufnr, root_markers)
      if root and keep(root) then
        on_dir(root)
      end
    end,
  })
  vim.lsp.enable(name)
end

for _, name in ipairs({ "basedpyright", "pyright", "pyrefly", "ty" }) do
  configure(name, function(root)
    return checker(root) == name
  end)
end

configure("ruff", function(root)
  return has_section(root, "tool.ruff")
end)
