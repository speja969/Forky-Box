--[[ Forky-Box: polutransparentna pozadina za conky (lua_draw_hook_pre)

 Crta crni pravougaonik sa zaobljenim uglovima ispod teksta. Radi i bez
 kompozitora (u VirtualBox-u picom ne radi): conky je pseudo-providan
 (prepiše deo slike sa radne površine), a pozadina se crta preko toga.
 Treba conky-all (cairo za Lua); conky-std ga nema.

 Podešavanje: promeni vrednosti ispod, pa Settings → Restart conky.
]]

local BG_ALPHA  = 0.6   -- providnost: 0 = nevidljivo, 1 = potpuno crno
local BG_RADIUS = 8     -- zaobljenje uglova u pikselima (0 = oštri uglovi)
local BG_R, BG_G, BG_B = 0, 0, 0   -- boja (0-1): crna

-- conky-std nema cairo: tada nema pozadine, ali conky radi normalno.
local have_cairo = pcall(require, 'cairo')
pcall(require, 'cairo_xlib')   -- conky 1.20.2+ ima xlib deo kao poseban modul

function conky_forky_bg()
    if not have_cairo or conky_window == nil then return end
    local w, h = conky_window.width, conky_window.height
    if w <= 0 or h <= 0 then return end

    local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable,
                                         conky_window.visual, w, h)
    local cr = cairo_create(cs)
    local r = math.min(BG_RADIUS, w / 2, h / 2)

    cairo_new_sub_path(cr)
    cairo_arc(cr, w - r, r,     r, -math.pi / 2, 0)
    cairo_arc(cr, w - r, h - r, r, 0,            math.pi / 2)
    cairo_arc(cr, r,     h - r, r, math.pi / 2,  math.pi)
    cairo_arc(cr, r,     r,     r, math.pi,      3 * math.pi / 2)
    cairo_close_path(cr)
    cairo_set_source_rgba(cr, BG_R, BG_G, BG_B, BG_ALPHA)
    cairo_fill(cr)

    cairo_destroy(cr)
    cairo_surface_destroy(cs)
end
