-- status bar at the bottom

return {
   'nvim-lualine/lualine.nvim',
   config = function()
      local function is_file_type(ft)
         local file_type = vim.fn.expand(vim.bo.filetype)

         return ft == file_type
      end

      local function is_alpha_file_type()
         return is_file_type('alpha')
      end

      local function is_help_file_type()
         return is_file_type('help')
      end

      local function is_lazy_file_type()
         return is_file_type('lazy')
      end

      local function is_nvim_tree_file_type()
         return is_file_type('NvimTree')
      end

      local function is_telescope_file_type()
         return is_file_type('TelescopePrompt')
      end

      local function is_any_ignored_file_type()
         if is_alpha_file_type()
             or is_help_file_type()
             or is_lazy_file_type()
             or is_nvim_tree_file_type()
             or is_telescope_file_type() then
            return false
         end

         return true
      end

      local function mode()
         local mode_info = vim.api.nvim_get_mode().mode

         if mode_info == 'n' then
            return ' '
         elseif mode_info == 'i' then
            return ' '
         elseif mode_info == 'v' then
            return ' '
         elseif mode_info == 'V' then
            return ' '
         elseif mode_info == '\22' then
            return ' '
         elseif mode_info == 'R' then
            return ' '
         elseif mode_info == 'r' then
            return ' '
         elseif mode_info == 's' then
            return ' '
         elseif mode_info == 'S' then
            return ' '
         elseif mode_info == 'c' then
            return ' '
         elseif mode_info == 't' then
            return ' '
         elseif mode_info == 'no' then
            return ' '
         else
            return ' '
         end
      end

      local function filename()
         if is_alpha_file_type() then
            return '  dashboard'
         elseif is_lazy_file_type() then
            return '  lazy'
         elseif is_help_file_type() then
            return '  help'
         elseif is_nvim_tree_file_type() then
            return '  nvimtree'
         elseif is_telescope_file_type() then
            return '  telescope'
         end

         local _, devicons = pcall(require, 'nvim-web-devicons')
         local f_name, f_extension = vim.fn.expand('%:t'), vim.fn.expand('%:e')
         local icon = devicons.get_icon(f_name, f_extension, { default = true }) or ''
         local file_name = vim.fn.expand('%:t:~')

         return icon .. ' ' .. file_name
      end

      require('lualine').setup({
         options = {
            component_separators = {
               left = '',
               right = '',
            },
            section_separators = {
               left = '',
               right = '',
            },
            globalstatus = true,
            enable_icons = true,
            theme = 'catppuccin-nvim',
         },
         sections = {
            lualine_a = {
               {
                  mode,
                  cond = is_any_ignored_file_type,
               },
            },
            lualine_b = {},
            lualine_c = {
               { filename },
               {
                  'diff',
                  cond = is_any_ignored_file_type,
                  symbols = {
                     added = '+',
                     modified = '~',
                     removed = '-'
                  },
               },
            },
            lualine_x = {
               {
                  'branch',
                  color = {
                     fg = require('catppuccin.palettes').get_palette('mocha').text
                  },
                  cond = is_any_ignored_file_type,
                  icon = {
                     ''
                  },
               },
               {
                  'diagnostics',
                  symbols = {
                     error = '  ',
                     warn = '  ',
                     info = '  ',
                     hint = '  ',
                  },
               },
            },
            lualine_y = {},
            lualine_z = {
               {
                  'progress',
                  cond = function()
                     return not is_telescope_file_type()
                  end
               },
            },
         },
         inactive_sections = {
            lualine_a = {},
            lualine_b = {},
            lualine_c = { filename },
            lualine_x = { 'location' },
            lualine_y = {},
            lualine_z = {},
         },
      })
   end,
}
