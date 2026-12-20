-- Árvore de arquivos (Neo-tree) na lateral esquerda: Ctrl+n ou Espaço+e
return {
  "nvim-neo-tree/neo-tree.nvim",
  opts = {
    window = { position = "left", width = 32 },
    filesystem = {
      follow_current_file = { enabled = true }, -- destaca o arquivo aberto
      filtered_items = {
        visible = true, -- mostra os ocultos (.env, .gitignore) em cinza
        hide_dotfiles = false,
        hide_gitignored = false,
      },
    },
  },
}
