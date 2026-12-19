-- Use the markdown parser for mdx files
vim.treesitter.language.register("markdown", "mdx")
-- Use the json parser for jsonl files
vim.treesitter.language.register("json", "jsonl")

-- On the `main` branch, nvim-treesitter only handles parser installation.
-- Highlighting, indentation, and folding must be enabled manually.
-- setup() accepts only install_dir there (ensure_installed and auto_install are
-- ignored), so install the list explicitly; already-installed parsers are skipped.
require("nvim-treesitter").install({
  "lua",
  "vim",
  "vimdoc",
  "python",
  "javascript",
  "typescript",
  "json",
  "yaml",
  "toml",
  "markdown",
  "markdown_inline",
  "bash",
  "regex",
  "go",
  "java",
  "ruby",
  "tlaplus",
  "astro",
  "css", -- astro <style> blocks inject css
})

-- Enable treesitter highlighting and indentation for all filetypes
vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})
