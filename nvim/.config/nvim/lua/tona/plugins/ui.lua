-- tiny-cmdline: el cmdline `:` como caja flotante. Con cmdheight=0 necesita dónde
-- aparecer, y cerca de arriba es donde ya están los ojos.
-- Requiere ui2, que se activa al final de config/options.lua.
vim.pack.add({ "https://github.com/rachartier/tiny-cmdline.nvim" })

require("tiny-cmdline").setup({
    -- Cmdline window width
    width = {
        value = "60%",  -- "N%" = fraction of editor columns, integer = absolute columns
        min = 40,       -- minimum width in columns
        max = 80,       -- maximum width in columns
    },

    -- Window position ("N%" = fraction of available space, integer = absolute columns/rows)
    position = {
        x = "50%",  -- horizontal: "0%" = left, "50%" = center, "100%" = right
        y = "20%",  -- vertical:   "0%" = top,  "50%" = center, "100%" = bottom
    },

    -- Border style for the floating window
    -- nil inherits vim.o.winborder at setup() time, falling back to "rounded"
    -- Set to "none" to disable the border
    border = nil,

    -- Horizontal offset of the completion menu anchor from the window's left inner edge
    -- Used to align blink.cmp / nvim-cmp menus with the cmdline window
    menu_col_offset = 3,

    -- Cmdline types rendered at the bottom of the screen instead of centered
    -- "/" and "?" (search) are kept native by default
    native_types = { "/", "?" },

    -- Dynamic popup title (rendered on the floating border)
    -- Disabled by default; set enabled = true to opt in
    -- Has no effect when border = "none" or when the cmdline is rendered via native_types
    title = {
        enabled = false,
        pos = "center",  -- "left" | "center" | "right"
    },

    -- Optional callback invoked after every reposition
    on_reposition = nil,
})
