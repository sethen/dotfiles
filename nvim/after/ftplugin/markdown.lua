local opt = vim.opt_local

-- markview falls back to raw pipes for tables when wrap is on, and list
-- draws dots over the padding it adds. window-local so code keeps both
opt.wrap = false
opt.list = false
