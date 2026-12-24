-- Executado pelos instaladores depois de Lazy sync.
local function verificar()
  for _, plugin in ipairs({ "LazyVim", "catppuccin", "neo-tree.nvim", "claudecode.nvim" }) do
    assert(vim.fn.isdirectory(vim.fn.stdpath("data") .. "/lazy/" .. plugin) == 1, "Falta " .. plugin)
  end
  assert((vim.g.colors_name or ""):match("^catppuccin"), "Catppuccin não carregou")
  local reg = require("mason-registry")
  vim.wait(8000)
  assert(vim.wait(900000, function()
    for _, pacote in ipairs(reg.get_all_packages()) do
      if pacote:is_installing() then return false end
    end
    return true
  end, 2000), "Tempo esgotado no Mason")
end

local ok, erro = pcall(verificar)
if not ok then
  print(erro)
  vim.cmd("cquit")
end
