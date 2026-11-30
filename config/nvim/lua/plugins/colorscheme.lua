-- colors/noctalia.lua is rendered by Noctalia from its palette
-- (modules/home/noctalia.nix), so it is gitignored. Noctalia sends running
-- Neovims SIGUSR1 after each palette change, and the colorscheme reloads
-- itself. Until Noctalia has written it once, LazyVim falls back to habamax.
return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "noctalia",
    },
  },
  {
    -- Snacks draws dotfiles and git-ignored files in the explorer with NonText,
    -- which is nearly the background in the noctalia scheme. Use Comment's
    -- color; the scheme reloads on SIGUSR1, so reapply on every ColorScheme.
    "folke/snacks.nvim",
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = function()
          local fg = vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg
          for _, g in ipairs({ "SnacksPickerPathHidden", "SnacksPickerPathIgnored" }) do
            vim.api.nvim_set_hl(0, g, { fg = fg })
          end
        end,
      })
    end,
  },
}
