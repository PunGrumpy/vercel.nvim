local util = require("vercel.util")

local M = {}

-- Thymer scales run from 50 (strongest text) to 950 (closest to the background).
-- Badges put step 100 on steps 800 and 900. The light steps are paler to keep that text at 4.5:1 or more.
local FADE = {
  dark = { [500] = 0.8, [600] = 0.62, [700] = 0.45, [800] = 0.3, [900] = 0.18, [950] = 0.1 },
  light = { [500] = 0.8, [600] = 0.5, [700] = 0.25, [800] = 0.08, [900] = 0.06, [950] = 0.03 },
}

---@param style "dark"|"light"
---@param text string readable on the background
---@param solid string
local function scale(style, text, solid)
  local ret = { [50] = text, [100] = text, [200] = text, [300] = text, [400] = solid }
  for step, alpha in pairs(FADE[style]) do
    ret[step] = util.blend_bg(solid, alpha)
  end
  return ret
end

---@param c ColorScheme
local function scales(c)
  local style = c._style
  -- Geist yellow is too pale for text on white.
  local yellow = style == "light" and c.orange or c.yellow
  local muted = util.blend_bg(c.fg_dark, 0.8)

  local ret = {
    bg = {
      [50] = c.fg_dark,
      [100] = muted,
      [150] = util.blend_bg(c.fg_dark, 0.7),
      [200] = util.blend_bg(c.fg_dark, 0.6),
      [300] = c.dark3,
      [400] = c.border,
      [500] = util.blend(c.border, 0.5, c.bg_highlight),
      [600] = c.bg_highlight,
      [700] = c.bg_dark,
      [800] = c.bg_dark,
      [900] = c.bg,
      [950] = c.bg,
    },
    text = {
      [50] = c.fg,
      [100] = c.fg,
      [200] = c.fg,
      [300] = c.fg,
      [400] = c.fg,
      [500] = util.blend(c.fg, 0.5, c.fg_dark),
      [600] = c.fg_dark,
      [700] = muted,
      [800] = muted,
      [900] = c.dark3,
      [950] = c.border,
    },
    red = scale(style, c.red, c.red1),
    orange = scale(style, c.orange, c.orange),
    yellow = scale(style, yellow, c.yellow),
    green = scale(style, c.green, c.green2),
    teal = scale(style, c.green1, c.teal),
    blue = scale(style, c.blue, c.blue2),
    purple = scale(style, c.purple, c.magenta),
    pink = scale(style, c.pink, c.magenta2),
  }
  -- Links, tags, and checkboxes use primary-500.
  ret.primary = vim.tbl_extend("force", scale(style, c.blue, c.blue), { [500] = c.blue })

  -- Geist has no color for these hues, so each one sits between its two neighbors.
  local between = {
    rose = { "red", "pink" },
    lime = { "yellow", "green" },
    cyan = { "teal", "blue" },
    sky = { "cyan", "blue" },
    indigo = { "blue", "purple" },
    fuchsia = { "purple", "pink" },
  }
  for _, hue in ipairs({ "rose", "lime", "cyan", "sky", "indigo", "fuchsia" }) do
    local a, b = ret[between[hue][1]], ret[between[hue][2]]
    ret[hue] = scale(style, util.blend(a[50], 0.5, b[50]), util.blend(a[400], 0.5, b[400]))
  end
  return ret
end

---@param colors ColorScheme
function M.generate(colors)
  local vars = {} ---@type string[]
  local palette = scales(colors)
  local names = vim.tbl_keys(palette) ---@type string[]
  table.sort(names)
  for _, name in ipairs(names) do
    local steps = vim.tbl_keys(palette[name]) ---@type number[]
    table.sort(steps)
    for _, step in ipairs(steps) do
      vars[#vars + 1] = ("  --color-%s-%d: %s;"):format(name, step, palette[name][step])
    end
  end

  local extended = setmetatable({
    scales = table.concat(vars, "\n"),
    primary_200 = palette.primary[200],
    primary_950 = palette.primary[950],
    tag_bg = palette.primary[900],
    warning_text = palette.yellow[50],
  }, { __index = colors })
  return util.template(M.template, extended)
end

M.template = [[
/* Vercel theme for Thymer (${_style}).
 * Settings > Theme > Add theme > Install from URL:
 * https://github.com/PunGrumpy/vercel.nvim/blob/main/extras/thymer/thymer-theme.json
 */

/* Geist Mono has no Thai glyphs. Sukhumvit Set ships with macOS and looks small beside Geist Mono at 100%. */
@font-face { font-family: "Geist Thai"; src: local("SukhumvitSet-Text"); font-weight: 400; size-adjust: 116%; unicode-range: U+0E00-0E7F; }
@font-face { font-family: "Geist Thai"; src: local("SukhumvitSet-Medium"); font-weight: 500; size-adjust: 116%; unicode-range: U+0E00-0E7F; }
@font-face { font-family: "Geist Thai"; src: local("SukhumvitSet-SemiBold"); font-weight: 600; size-adjust: 116%; unicode-range: U+0E00-0E7F; }
@font-face { font-family: "Geist Thai"; src: local("SukhumvitSet-Bold"); font-weight: 700; size-adjust: 116%; unicode-range: U+0E00-0E7F; }

html:root {
  color-scheme: ${_style};

${scales}
  --color-bg-500-50: ${border}80;
  --color-bg-950-50: ${bg}cc;
  --color-primary-400-10: ${blue}1a;
  --color-primary-400-70: ${blue}b3;
  --color-primary-200-50: ${primary_200}80;
  --color-primary-950-20: ${primary_950}33;
  --color-primary-text-100: ${fg};

  --font-mono: "Geist Mono", "GeistMono Nerd Font Mono", "Geist Thai", "Noto Sans Thai", ui-monospace, Menlo, Consolas, monospace;
  --font-sans: var(--font-mono);
  --font-weight-normal: 400;
  --radius-normal: 6px;
  --radius-larger: 8px;

  --divider-color: ${border};
  --thin-divider-color: ${border};
  --panel-sizer-border-color: ${border};
  --panel-title-bottom-border: ${border};
  --cards-border-color: ${border};
  --modal-border: ${border};
  --cmdpal-border-color: ${border};
  --sidebar-toggler-border: ${border};

  --side-bg-active-focus: ${border};
  --side-fg-active-focus: ${fg};
  --cmdpal-bg-color: ${bg};
  --cmdpal-selected-bg-color: ${border};
  --cmdpal-selected-fg-color: ${fg};
  --select-bg-color: ${border};
  --select-fg-color: ${fg};
  --selection-bg: ${bg_visual};
  --selection-fg: ${fg};
  --ed-selection-self-bg: ${bg_visual};

  --button-primary-bg-color: ${fg};
  --button-primary-border-color: ${fg};
  --button-primary-fg-color: ${bg};
  --button-primary-bg-hover-color: ${fg_dark};
  --button-primary-border-hover-color: ${fg_dark};

  --link-color: ${blue};
  --link-hover-color: ${blue2};
  --link-visited-color: ${blue};
  --tag-fg-color: ${blue};
  --tag-bg-color: ${tag_bg};
  --text-ok: ${green};
  --text-status-online: ${green};
  --text-warning: ${warning_text};
  --text-error: ${red};
  --text-status-error: ${red};
}

/* Thymer hardcodes the highlight.js colors. */
html:root :is(.hljs-comment, .hljs-quote) { color: ${comment}; }
html:root :is(.hljs-keyword, .hljs-operator, .hljs-tag) { color: ${pink}; }
html:root :is(.hljs-string, .hljs-regexp, .hljs-addition) { color: ${green}; }
html:root :is(.hljs-title, .hljs-name, .hljs-section, .hljs-type) { color: ${purple}; }
html:root :is(.hljs-number, .hljs-literal, .hljs-attr, .hljs-attribute, .hljs-built_in) { color: ${blue}; }
html:root :is(.hljs-meta, .hljs-symbol) { color: ${orange}; }
html:root :is(.hljs-variable, .hljs-params, .hljs-subst) { color: ${fg}; }
html:root .hljs-deletion { color: ${red}; }
]]

return M
