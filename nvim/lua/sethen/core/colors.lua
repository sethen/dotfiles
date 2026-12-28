-- the shared palette, theme/colors.toml in the repo, as { blue = '#89b4fa', ... }.
-- nvim's config directory is a link into the repo, so theme/ is beside where it
-- really is. empty when the file is not there, which leaves catppuccin its own
local config = vim.fn.resolve(vim.fn.stdpath('config'))
local file = io.open(vim.fs.dirname(config) .. '/theme/colors.toml')
local colors = {}

if file then
   for line in file:lines() do
      local name, value = line:match('^([%w_]+) = "(#%x+)"')

      if name then
         colors[name] = value
      end
   end

   file:close()
end

return colors
