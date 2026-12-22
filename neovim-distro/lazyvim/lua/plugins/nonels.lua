return {
  "nvimtools/none-ls.nvim",
  optional = true,
  opts = function(_, opts)
    local nls = require("null-ls")
    opts.sources = opts.sources or {}

    -- drop the stock markdownlint source registered by LazyVim
    opts.sources = vim.tbl_filter(function(source)
      return source.name ~= "markdownlint"
    end, opts.sources)

    table.insert(opts.sources, nls.builtins.formatting.prettier)
    table.insert(
      opts.sources,
      nls.builtins.diagnostics.markdownlint.with({
        extra_args = { "--disable", "MD013" },
      })
    )
  end,
}
