import QtQuick
import qs.Commons as Commons
import "Palette.js" as Palette

// The calendar's colors, derived from the active Omarchy theme. Everything is
// bound to Commons.Color, which omarchy-shell updates on a theme switch, so an open
// calendar recolors live. Secondary inks fade toward the card's background
// rather than toward black, so they work on light and dark themes alike.
//
// Always write Commons.Color: since Qt 6.12 a bare Color is QtQuick's own type,
// which has none of the theme's colors.
QtObject {
    // The card may be translucent; judge contrast on what it is laid over.
    readonly property color background: solid(Palette.mix(Commons.Color.background, Commons.Color.popups.background, Commons.Color.popups.background.a))
    readonly property color foreground: Commons.Color.popups.text
    // Labels and weekends.
    readonly property color dim: ink(Palette.mix(background, foreground, 0.65), 4.5)
    // Week numbers and days outside the month.
    readonly property color faint: ink(Palette.mix(background, foreground, 0.4), 3)
    readonly property color accent: ink(Commons.Color.accent, 4.5)
    readonly property color urgent: ink(Commons.Color.urgent, 4.5)

    // Text on a solid fill: whichever end of the theme stands out more.
    function textOn(fill) {
        return Palette.contrast(background, fill) >= Palette.contrast(foreground, fill) ? background : foreground;
    }

    function solid(c) {
        return Qt.rgba(c.r, c.g, c.b, 1);
    }

    function ink(c, ratio) {
        return solid(Palette.readable(c, background, foreground, ratio));
    }
}
