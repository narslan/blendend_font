# BlendendFont

Font discovery and font loading for [`blendend`](https://github.com/narslan/blendend).

`BlendendFont` scans configured and system font directories on startup, indexes font families and variations (`.ttf`, `.otf`) in an in-memory ETS table, and provides concise macros so you can load fonts in your `blendend` code without hardcoding filesystem paths.

---

## Features

* Populates a public ETS table at boot, allowing processes to fast look up font.
* It discovers OS system fonts and supports custom application font directories via configuration.
* `import BlendendFont` to load fonts directly by family name, style/weight, or face ID (`font/2`, `font/3`, `font_face/2`).

---

## Installation

Add `blendend_font` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:blendend_font, "~> 0.1.0"}
  ]
end
```

---

## Configuration

By default, `BlendendFont` scans standard Linux and macOS user/system font directories (`~/.fonts`, `/usr/share/fonts` etc...).

You can add custom directories (such as your host application's `priv/fonts` folder) or disable system font scanning in `config/config.exs`:

```elixir
config :blendend_font,
  font_paths: ["priv/fonts"],
  include_system_fonts: true
```

---

## Usage

### Loading Fonts in Blendend (`import BlendendFont`)

```elixir
import BlendendFont

# Load default Regular variation by family name or slug
{:ok, regular_font} = font("Alegreya Sans", 28.0)

# Load a specific style/weight
{:ok, bold_font} = font("Alegreya Sans", 28.0, "Bold")

# Load directly by normalized face ID
{:ok, mono_font} = font_face("maplemono-regular", 16.0)
```

### Querying Families & Faces (For UI Selectors)

```elixir
# List all discovered font families, returns a list of %BlendendFont.Family{} structs
BlendendFont.families()

# List all family display names
BlendendFont.family_names()
#=> ["Alegreya Sans", "IBM Plex Mono", "Maple Mono"]

# Fetch a family by name or slug
{:ok, family} = BlendendFont.fetch("Alegreya Sans")

# Fetch a specific face within a family
{:ok, face} = BlendendFont.fetch("Alegreya Sans", "Bold")

# Fetch a face directly by face ID
{:ok, face} = BlendendFont.fetch_face("ibm-plex-mono-semibold")

# Re-scan disk directories at runtime
:ok = BlendendFont.refresh()
```

---

## License

MIT
