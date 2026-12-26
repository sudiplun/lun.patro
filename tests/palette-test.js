// Contrast tests for Palette.js, on a dark and a light theme.
// Run with: node tests/palette-test.js

"use strict"

const path = require("path")
const Palette = require(path.join(__dirname, "..", "Palette.js"))

let failures = 0

function assert(condition, message) {
  if (!condition) failures++
  console[condition ? "log" : "error"]((condition ? "ok: " : "FAIL: ") + message)
}

function hex(value) {
  const channel = function (i) { return parseInt(value.slice(i, i + 2), 16) / 255 }
  return { r: channel(1), g: channel(3), b: channel(5) }
}

const black = hex("#000000")
const white = hex("#ffffff")
assert(Math.abs(Palette.contrast(black, white) - 21) < 0.001, "contrast: black on white is 21")

const themes = {
  dark: { bg: hex("#1a1b26"), fg: hex("#c0caf5"), accent: hex("#7aa2f7") },
  light: { bg: hex("#eff1f5"), fg: hex("#4c4f69"), accent: hex("#df8e1d") }
}

for (const name in themes) {
  const t = themes[name]
  const dim = Palette.readable(Palette.mix(t.bg, t.fg, 0.65), t.bg, t.fg, 4.5)
  const faint = Palette.readable(Palette.mix(t.bg, t.fg, 0.4), t.bg, t.fg, 3)
  const accent = Palette.readable(t.accent, t.bg, t.fg, 4.5)
  const full = Palette.contrast(t.fg, t.bg)
  assert(Palette.contrast(dim, t.bg) >= 4.5, name + ": dim is readable")
  assert(Palette.contrast(faint, t.bg) >= 3, name + ": faint is visible")
  assert(Palette.contrast(accent, t.bg) >= 4.5, name + ": accent is readable")
  assert(Palette.contrast(dim, t.bg) < full, name + ": dim recedes from foreground")
  assert(Palette.contrast(faint, t.bg) < Palette.contrast(dim, t.bg), name + ": faint recedes from dim")
}

const kept = Palette.readable(themes.dark.accent, themes.dark.bg, themes.dark.fg, 4.5)
assert(Palette.contrast(kept, themes.dark.accent) === 1, "readable: keeps a color that already passes")

console.log("\n" + (failures === 0 ? "ALL TESTS PASSED" : failures + " TEST(S) FAILED"))
process.exit(failures === 0 ? 0 : 1)
