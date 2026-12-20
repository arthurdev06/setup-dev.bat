-- Claude Code dentro do Neovim (extra ai.claudecode do LazyVim).
-- O extra só carrega pelos atalhos (Espaço a c...); aqui os comandos
-- :ClaudeCode também passam a funcionar digitados.
return {
  {
    "coder/claudecode.nvim",
    cmd = {
      "ClaudeCode",
      "ClaudeCodeFocus",
      "ClaudeCodeSend",
      "ClaudeCodeAdd",
      "ClaudeCodeTreeAdd",
      "ClaudeCodeDiffAccept",
      "ClaudeCodeDiffDeny",
    },
  },
}
