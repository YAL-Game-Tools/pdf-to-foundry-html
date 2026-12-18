# YAL's PDF to Foundry Journal Converter

**Quick links:** [web version](https://yal.cc/game-tools/pf2e/pdf/)

This tool extracts text and images from Paizo-style PDFs! Primarily to make it easier to bring adventures without official modules into Foundry, but you might find other uses for it too.

![A screenshot of tool in action](./screenshot.webp)

What it can do:
- Extract text while preserving headers, paragraphs, and (some) formatting
- (optionally) Convert checks/saves like `DC 16 Nature` into `@Check[Nature|dc:16]` Foundry buttons
- Extract raster images for tokens/backgrounds/maps in format of your choice

Limitations:
- Paragraph assembly is based on label positions and thus can be fooled if the rules are broken (such as when text flows around an image)
- Column detection can misfire on pages with big side-blocks (e.g. World Guides), but you can adjust the numbers by hand
- Bold/italic formatting isn't always preserved because PDFs don't always contain font information
- Monster stat blocks don't read very well because they have *inverted* indentation rules, but then you already have these in Foundry

Generally the tool should work for first-party books, translations, *most* third-party books, and even just homebrew documents that were compiled with PF2e-TeX.

## Building

Install [Haxe](https://haxe.org/) (see above);
```
haxe build.hxml
```
If all is well, a new `script.js` should manifest in the `bin/` directory.

## Credits

- A tool by [YellowAfterlife](https://yal.cc/)!
- Written in Haxe
- Uses [pdf.js](https://github.com/mozilla/pdf.js/) for rendering PDFs

<!--
TODO:
Colors? https://medium.otranslator.com/pdf-transaction-how-to-use-pdf-js-b669f092fc1d https://stackoverflow.com/questions/27713660/pdf-js-get-the-text-colour
-->