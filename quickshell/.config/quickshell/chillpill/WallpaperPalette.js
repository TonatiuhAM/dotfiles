.pragma library

// Builds a ChillPill theme (same keys as share/themes/*.json) out of the colors taken from the
// wallpaper: Material tokens, like the ones Noctalia or matugen write.

function rgb(hex) {
  return [1, 3, 5].map(i => parseInt(hex.substr(i, 2), 16) / 255)
}

function hex(c) {
  return "#" + c.map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join("")
}

function hsl(color) {
  const [r, g, b] = rgb(color)
  const max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min, l = (max + min) / 2
  if (d === 0) return [0, 0, l]
  const h = max === r ? ((g - b) / d + 6) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4
  return [h * 60, d / (1 - Math.abs(2 * l - 1)), l]
}

function fromHsl(h, s, l) {
  const a = s * Math.min(l, 1 - l)
  const f = n => {
    const k = (n + h / 30) % 12
    return l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1))
  }
  return hex([f(0), f(8), f(4)])
}

function mix(a, b, t) {
  const x = rgb(a), y = rgb(b)
  return hex(x.map((v, i) => v + (y[i] - v) * t))
}

// leans a fixed color (green = good...) towards the main one, without changing what it means
function harmonize(color, main) {
  const [h, s, l] = hsl(color)
  const [mh, ms] = hsl(main)
  if (ms < 0.05) return color
  const diff = ((mh - h + 540) % 360) - 180
  return fromHsl((h + Math.sign(diff) * Math.min(15, Math.abs(diff) / 2) + 360) % 360, s, l)
}

function build(t) {
  // Material's own surfaces are almost black: these are its dark secondary tones, which do
  // carry the wallpaper's hue. Capped, some wallpapers give very vivid ones
  const [hue, sat] = hsl(t.on_secondary_fixed)
  const surface = l => fromHsl(hue, Math.min(sat, 0.28) * (1 - (l - 12) / 60), l / 100)

  const main = t.primary, onMain = t.on_primary
  const fg = t.on_surface, soft = t.on_surface_variant, dim = t.outline, red = t.error
  const tone = c => harmonize(c, main)
  const green = tone("#a6e3a1"), yellow = tone("#f9e2af"), orange = tone("#fab387")
  const blue = tone("#89b4fa"), sky = tone("#89dceb"), purple = tone("#cba6f7")

  const bg = surface(14.5), bg2 = surface(18.5), bg3 = surface(21), bg4 = surface(23.5)
  const bg5 = surface(26.5), bg7 = surface(31), bg9 = surface(36), bgD = surface(11.5)

  return {
    name: "Wallpaper", variant: "dark",
    bg: bg, bg1: surface(16.5), bg2: bg2, bg3: bg3, bg4: bg4, bg5: bg5,
    bg6: surface(29), bg7: bg7, bg8: surface(33.5), bg9: bg9,
    bgD: bgD, bgD1: surface(12.5),
    fg: fg, fg1: fg, fg2: fg, fg3: mix(fg, soft, 0.5), fg4: soft, fg5: dim,
    fg6: mix(dim, bg, 0.2), fg7: mix(dim, bg, 0.4), fg8: bg5, fgL: fg,
    fg3D: soft, fg4D: mix(fg, soft, 0.5),
    sliderBg: main, accent: main, coverArtGlowShadow: main,
    borderBg: mix(dim, bg, 0.2), borderBg1: mix(dim, bg, 0.4), borderBg2: bg7, borderBg3: bg4,
    borderBg4: bg3, borderBgFocus: main, borderBgFocus1: mix(main, bg, 0.3),
    focusBg: bg4, focusBg1: bg7, focusBgD: bg2, focusBgL: bg9,
    focusFg: fg, focusFg1: mix(fg, soft, 0.5), focusFg2: soft,

    ok: green, okShell: green, warnMed: yellow, warning: yellow,
    danger: red, deleting: red, mutedFg: red, mutedFgSlider: red, fgMuted: dim,

    netFg: main, netFgOff: dim, netConnected: main, netConnectedFg: onMain, netFail: red,
    netBtn: main, netBtnHover: mix(main, fg, 0.3), btDeviceOff: dim,
    vpnFg: green, vpnOkFg: green, ipFg: main,

    ccActiveBg: mix(bg, main, 0.18), ccActiveBg2: mix(bg, main, 0.18), ccActiveFg: main,
    ccDndBg: bg4, ccDndFg: fg,
    timerFg: main, timerRunningFg: main, burstFg: orange,
    burstPalette: [yellow, red, blue, purple, t.tertiary, main],

    powerLock: main, powerSleep: t.tertiary, powerLogout: orange, powerRestart: orange,
    powerShutdown: red, powerLogoutPending: orange, powerRestartConfirm: orange, powerLogoutConfirm: orange,

    weatherText: fg, weatherCondition: dim, weatherTemp: soft, weatherDay: dim, weatherFeels: orange,
    weatherHumidity: sky, weatherWind: green, weatherSunrise: yellow, weatherSunset: orange,
    weatherClear: yellow, weatherCloudy: soft, weatherRain: blue, weatherThunder: yellow, weatherSnow: sky,

    notificationFg: soft, notifFg: t.tertiary, dateFg: soft, todayFg: main, calendarBg: bgD, osdBarBg: bg5,
    scrollIdle: bg7, scrollHover: mix(dim, bg, 0.2), scrollPressed: dim,
    wsActiveBg: main, wsActiveFg: onMain, wsInactiveBg: bg4, wsInactiveFg: soft,
    rowBg: bg2, heroBg: bg2, toggleOffBg: bg4, notifHeaderBg: bg4, clearAllBg: bg2, clearAllBgHover: bg3
  }
}

// the theme halfway between two, so a new wallpaper doesn't change the colors at once
function between(from, to, t) {
  const plain = c => typeof c === "string" && /^#[0-9a-f]{6}$/i.test(c)
  const out = {}
  for (const key in to) out[key] = plain(from[key]) && plain(to[key]) ? mix(from[key], to[key], t) : to[key]
  return out
}
