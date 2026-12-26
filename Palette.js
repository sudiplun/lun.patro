// Contrast helpers for PatroTheme.qml. Colors are anything with r, g and b
// channels from 0 to 1, which QML colors are; results are plain {r, g, b}.

function mix(a, b, t) {
    return {
        r: a.r + (b.r - a.r) * t,
        g: a.g + (b.g - a.g) * t,
        b: a.b + (b.b - a.b) * t
    };
}

function linear(v) {
    return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
}

function luminance(c) {
    return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
}

// WCAG contrast ratio, from 1 to 21.
function contrast(a, b) {
    var la = luminance(a);
    var lb = luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

// Moves color toward ink only as far as it takes to reach ratio on
// background. A color that is already readable is returned as the theme set it;
// if even ink falls short, ink is the best the theme offers.
function readable(color, background, ink, ratio) {
    for (var step = 0; step < 20; step++) {
        var candidate = mix(color, ink, step / 20);
        if (contrast(candidate, background) >= ratio)
            return candidate;
    }
    return mix(ink, ink, 0);
}

if (typeof module !== "undefined")
    module.exports = { mix: mix, contrast: contrast, readable: readable };
