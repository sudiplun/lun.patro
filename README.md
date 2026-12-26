# My Nepali Patro

A clock for the [Omarchy](https://omarchy.org) bar with a Nepali calendar popup. It shows Bikram Sambat (BS) and Gregorian (AD) dates, public holidays, and tithi, and follows your Omarchy theme.

![The calendar popup in BS mode](preview.png)

## Install

```bash
omarchy plugin add https://github.com/sudiplun/lun.patro.git --enable
```

It can replace the built-in clock, which you can turn off with `omarchy plugin disable omarchy.clock`.

To move it on the bar:

```bash
omarchy bar move lun.patro --section center
```

To update it later:

```bash
omarchy plugin update lun.patro
```

## Dependencies

- Omarchy with `omarchy-shell`.
- The Noto Sans Devanagari font, from the `noto-fonts` package. Without it, Nepali text uses a fallback font.

There is nothing else to install or set up.

## Usage

On the bar:

| Click  | Action                    |
| ------ | ------------------------- |
| Left   | Open or close the calendar |
| Right  | Switch to the next time format |
| Middle | Choose a timezone         |

In the calendar:

| Key or mouse               | Action                             |
| -------------------------- | ---------------------------------- |
| Left / Right, `[` / `]`, scroll | Previous or next month        |
| Up / Down, `{` / `}`       | Previous or next year              |
| `t`, Enter                 | Back to today                      |
| `b` / `a`                  | Switch to BS / AD                  |
| `w`                        | Start AD weeks on Sunday or Monday |
| Hover or click a day       | Show its holiday or tithi          |
| Double-click the year bar  | Set up the life counter            |
| Escape                     | Close                              |

Saturdays and public holidays use the theme's red. A dot marks a day with a holiday, observance, or tithi. BS weeks are counted from 1 Baisakh, and AD weeks are ISO weeks.

The bar above the month name shows how much of the year is done. The life counter adds a second bar once you enter a birth year (AD) and a life expectancy. Clear the birth year to hide it.

To open the calendar from a script or a keybinding:

```bash
omarchy-shell lun.patro toggle
```

## Configure

Settings are saved with the widget in `~/.config/omarchy/shell.json`. Change them with `omarchy bar set`; values that are not text need `--json`:

```bash
omarchy bar set lun.patro calendarMode ad
omarchy bar set lun.patro showNepali true --json
```

| Key              | Default         | Description                                                       |
| ---------------- | --------------- | ----------------------------------------------------------------- |
| `calendarMode`   | `"bs"`          | Calendar in the popup: `"bs"` or `"ad"`                           |
| `showNepali`     | `false`         | Show the BS date on the bar instead of the time. Right-click then does nothing. |
| `format`         | `"dddd HH:mm"`  | Time format on a horizontal bar                                   |
| `verticalFormat` | `"HH\n—\nmm"`   | Time format on a vertical bar                                     |
| `weekStartDay`   | from language   | First day of the AD week, such as `"sunday"` or `"monday"`        |
| `birthYear`      | `0`             | Birth year (AD) for the life counter. `0` hides it.               |
| `lifeExpectancy` | `90`            | Years the life counter measures against                           |

## Limitations

- BS dates cover 2070–2090 BS (2013–2034 AD).
- Dashain, Tihar, and Teej are not marked yet.

## Permissions

Omarchy plugins run unsandboxed, with your user's permissions. This one makes no network requests, needs no root access, and installs no services. It saves its settings to `shell.json`, and middle-click runs Omarchy's own `omarchy-menu-timezone`.

## Remove

```bash
omarchy plugin remove lun.patro
```

If you turned off the built-in clock, bring it back with `omarchy plugin enable omarchy.clock`.

## Development

```bash
omarchy plugin validate .
for t in tests/*.js; do node "$t"; done
```

## Credits and license

- Based on Omarchy's built-in `omarchy.clock`.
- Holidays and tithi are adapted from [yogeshojha/patro](https://github.com/yogeshojha/patro) (MIT).
- BS month lengths come from [medic/bikram-sambat](https://github.com/medic/bikram-sambat) (Apache 2.0).

Made by [sudiplun](https://github.com/sudiplun). Licensed under the [MIT License](LICENSE); see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the parts from other projects.
