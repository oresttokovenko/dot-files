require("mason").setup({
  ui = {
    border = "rounded",
  },
})

-- Ensure these Mason packages are installed
-- Ocaml LSP is intalled manually via Opam
-- so that it plays nicely with the switch system
local ensure_installed = {
  "lua-language-server",
  "basedpyright",
  "ruff",
  "pyright",
  "ty",
  "pyrefly",
  "tinymist",
  "html-lsp",
  "css-lsp",
  "typescript-language-server",
  "astro-language-server",
  "kotlin-language-server",
  "gopls",
  "sqruff",
  "rust-analyzer",
  "bash-language-server",
  "yaml-language-server",
  "taplo",
  "json-lsp",
  "dockerfile-language-server",
  "terraform-ls",
  "helm-ls",
  "clice",
  "just-lsp",
  "gradle-language-server",
  "docker-compose-language-service",
  "gh-actions-language-server",
  "mdx-analyzer",
  "marksman",
  "ruby-lsp",
  "rubocop",
  "buf",
  -- Bazel
  "starpls",
  "bazelrc-lsp",
  -- Java (jdtls is started via ftplugin/java.lua, not vim.lsp.enable)
  "jdtls",
  "java-debug-adapter",
  "java-test",
}

local mason_registry = require("mason-registry")

for _, tool in ipairs(ensure_installed) do
  local ok, p = pcall(mason_registry.get_package, tool)
  if not ok then
    vim.notify("Mason: package not found in registry: " .. tool, vim.log.levels.WARN)
  elseif not p:is_installed() then
    p:install()
  end
end

-- Add nvim-cmp capabilities to LSP servers
local capabilities = require("cmp_nvim_lsp").default_capabilities()
capabilities.workspace = capabilities.workspace or {}
capabilities.workspace.didChangeWatchedFiles = { dynamicRegistration = true }
vim.lsp.config("*", {
  capabilities = capabilities,
})

-- Load all LSP server configurations
require("lsp.lua_ls")
require("lsp.python")
require("lsp.tinymist")
require("lsp.html")
require("lsp.cssls")
require("lsp.ts_ls")
require("lsp.astro")
require("lsp.kotlin_language_server")
require("lsp.gopls")
require("lsp.sqruff")
require("lsp.rust_analyzer")
require("lsp.bashls")
require("lsp.yamlls")
require("lsp.taplo")
require("lsp.jsonls")
require("lsp.dockerls")
require("lsp.terraformls")
require("lsp.helm_ls")
require("lsp.clice")
require("lsp.just")
-- require("lsp.gradle_ls")  -- parked: mason VSIX is pipe-only, no stdio server (see the note in lsp/gradle_ls.lua)
require("lsp.docker_compose_language_service")
-- OCaml LSP - only load if available (installed via opam)
local ok, _ = pcall(require, "lsp.ocamllsp")
if not ok then
  vim.notify("ocaml-lsp-server not found - install via: opam install ocaml-lsp-server", vim.log.levels.WARN)
end
require("lsp.gh_actions_ls")
require("lsp.mdx_analyzer")
require("lsp.marksman")
require("lsp.ruby_ls")
require("lsp.buf_ls")
require("lsp.starpls")
require("lsp.bazelrc_ls")
require("lsp.quint")
require("lsp.lean")
local ok, _ = pcall(require, "lsp.alloy_ls")
if not ok then
  vim.notify("alloy not found - install via: brew install alloy-analyzer", vim.log.levels.WARN)
end
