-- Baixa o lazy.nvim (gerenciador de plugins) na primeira vez
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Não consegui baixar o lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nAperte qualquer tecla para sair..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

local function tem(programa)
  return vim.fn.executable(programa) == 1
end

require("lazy").setup({
  spec = {
    -- LazyVim: a base com tudo de IDE (LSP, autocompletar, busca, git, formatação)
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },

    -- Extras (o mesmo que ligar pelo :LazyExtras)
    { import = "lazyvim.plugins.extras.editor.neo-tree" }, -- árvore de arquivos na lateral
    { import = "lazyvim.plugins.extras.ai.claudecode" }, -- Claude Code dentro do Neovim
    { import = "lazyvim.plugins.extras.coding.mini-surround" }, -- trocar aspas/parênteses em volta
    { import = "lazyvim.plugins.extras.util.mini-hipatterns" }, -- mostra as cores (#cba6f7) no código
    { import = "lazyvim.plugins.extras.formatting.prettier" },
    { import = "lazyvim.plugins.extras.linting.eslint" },
    { import = "lazyvim.plugins.extras.lang.typescript" },
    { import = "lazyvim.plugins.extras.lang.tailwind" },
    { import = "lazyvim.plugins.extras.lang.python" },
    { import = "lazyvim.plugins.extras.lang.json" },
    { import = "lazyvim.plugins.extras.lang.markdown" },
    { import = "lazyvim.plugins.extras.lang.yaml" },
    { import = "lazyvim.plugins.extras.lang.toml" },
    { import = "lazyvim.plugins.extras.lang.docker" },
    { import = "lazyvim.plugins.extras.lang.git" },
    -- Linguagens do perfil Completo: só entram se o compilador estiver instalado
    { import = "lazyvim.plugins.extras.lang.go", enabled = tem("go") },
    { import = "lazyvim.plugins.extras.lang.rust", enabled = tem("cargo") },
    { import = "lazyvim.plugins.extras.lang.java", enabled = tem("java") },
    { import = "lazyvim.plugins.extras.lang.dotnet", enabled = tem("dotnet") },

    -- Suas configurações (lua/plugins/*.lua)
    { import = "plugins" },
  },
  defaults = {
    lazy = false,
    version = false, -- sempre a versão mais nova de cada plugin
  },
  install = { colorscheme = { "catppuccin", "habamax" } },
  checker = { enabled = true, notify = false }, -- procura atualizações sem ficar avisando
  rocks = { enabled = false }, -- nenhum plugin daqui precisa do luarocks
  performance = {
    rtp = {
      disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
    },
  },
})
