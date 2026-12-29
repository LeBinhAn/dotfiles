return {
  "nvim-neo-tree/neo-tree.nvim",
  branch = "v3.x",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-tree/nvim-web-devicons", -- not strictly required, but recommended
    "MunifTanjim/nui.nvim",
    -- "3rd/image.nvim", -- Optional image support in preview window: See `# Preview Mode` for more information
  },
  opts = {
    window = {
      position = "right",
    },
    filesystem = {
      filtered_items = {
        visible = true, -- show hidden files dimmed/distinct instead of omitting them
        hide_dotfiles = false,
        never_show = {
          "node_modules",
        },
        hide_by_name = {
          "dist",
          "build",
        },
      },
    },
  },
}
