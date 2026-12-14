# Lucid

An offline menu explorer for a single-player GTA VI mod project. Browse 13 sections, the home screen and two vehicle editors in **Full** and **Compact** layouts.

Open [index.html](index.html) on GitHub, choose **Download raw file**, then open the downloaded file in your browser. The explorer works offline without a server.

Use the screen list or the left and right arrow keys to browse. Press **C** to switch layouts. On a phone, use the screen picker at the top.

![Player controls in Full layout](preview.svg)

The explorer renders sample menu state. Buttons inside the preview illustrate controller prompts. The gallery has no game connection, so selecting a screen cannot change a save. No game files, screenshots, runtime or mod loader are included.

## Change a screen

1. Open [the Player example](views/full-02-player.view). Fields are separated by tabs. Keep empty fields and the final tab on rows that end in a blank value.
2. Change a row label or value. For a slider, the fields after `slider` are the draft, applied value, minimum, maximum and unit.
3. Install Haxe 4.3.7 and run the following commands from the repository root.

```sh
haxe build.hxml
haxe test.hxml
```

The build writes `index.html` and `preview.svg`. The tests parse each screen, check layout selection and SVG output, and compare a fresh render against the checked-in explorer.

## Renderer

[Parser](src/Parser.hx) turns a tab-separated screen into a [View](src/View.hx). [Layout](src/Layout.hx) places the controls and [Svg](src/Svg.hx) exports the drawing. [Gallery](src/Gallery.hx) embeds the drawings in [the HTML template](src/gallery.html). The renderer uses only the Haxe standard library.

Text measurements use DejaVu Sans metrics. See the [font notice](DejaVu-LICENSE). Browser font substitution may change the spacing.

Lucid is an independent fan project. It is unaffiliated with Rockstar Games or Take-Two Interactive.
