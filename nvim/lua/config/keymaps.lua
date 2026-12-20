-- Atalhos extras. Os do LazyVim continuam valendo (Espaço abre o menu com todos).
-- Padrões: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
local map = vim.keymap.set

-- Explorador de arquivos na lateral. Espaço+e também abre (padrão do LazyVim).
map("n", "<C-n>", "<cmd>Neotree toggle reveal<cr>", { desc = "Explorador de arquivos (abre/fecha)" })

-- Achar arquivo pelo nome, como no VS Code. Espaço+Espaço também faz isso.
map("n", "<C-p>", function()
  LazyVim.pick("files")()
end, { desc = "Achar arquivo" })
