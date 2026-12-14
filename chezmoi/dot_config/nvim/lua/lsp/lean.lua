-- Lean 4 ships its language server (`lean --server`), no separate install.
-- Inside a lake project use `lake serve` so project imports resolve.
vim.lsp.config("lean", {
  cmd = function(dispatchers, config)
    local root = config.root_dir
    if root and vim.fs.find({ "lakefile.toml", "lakefile.lean" }, { path = root, upward = false, limit = 1 })[1] then
      return vim.lsp.rpc.start({ "lake", "serve" }, dispatchers, { cwd = root })
    end
    return vim.lsp.rpc.start({ "lean", "--server" }, dispatchers)
  end,
  filetypes = { "lean" },
  root_markers = { "lakefile.toml", "lakefile.lean", "lean-toolchain" },
})

vim.lsp.enable("lean")
