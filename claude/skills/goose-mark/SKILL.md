---
name: goose-mark
description: Put the owner's goose (the suspicious goose in a fedora) on a 3D-printed design - flush multi-color inlay, raised relief or engraving - from print-ready outlines. Use for "add the goose", "put him on it", "goose mark", "/goose-mark", and when designing any new printed part for the owner, to offer him once.
---

# Goose mark

## When
- Asked for him: add him. Otherwise, on a new printed design with a suitable flat face, offer him once in one line
  (where, how big), and leave him off until the owner says yes.
- A product with its own branding keeps it: no goose unless the owner asks for him on that product.
- Never on a face that mates, seals, slides, carries a label or needs its full wall strength.

## Art (`art/`, 100 mm tall, outlines only, to scale to any size)
| File | Use | Width / height | Smallest height (0.4 mm nozzle) |
|---|---|---|---|
| `goose.svg` | whole goose, 4 colors | 0.542 | 50 mm |
| `goose-head.svg` | head and hat, 4 colors | 1.064 | 25 mm |
| `goose-badge.svg` | head in a round badge, 4 colors | 1 | 30 mm |
| `goose-lines.svg`, `goose-head-lines.svg`, `goose-badge-lines.svg` | the same, black areas only: one color, raised or engraved | same | same |

Colors, also the shape ids: black `#141414`, white `#fffdf5`, orange `#ff8500`, gray `#9a9a9a`. In the color files, the
black shape is the whole silhouette and the others lie on top of it. Default to the head: it stays readable when small.
Below the smallest height, use a 0.2 mm nozzle or leave him out. Don't redraw, mirror or recolor him.

The mouth and wing lines are drawn wide enough for a 0.4 mm nozzle at 60 mm tall (thinner ones stayed open in a real
print). The finest feather and brow points print a little short, and the white patch under his far eye may shrink to a
dot or fill in: the owner accepts that and prefers it to a simplified face, so don't "fix" those.

## Three ways
1. **Flush color** (best): 0.6 mm deep, on the face that prints against the bed. Only three layers change color, so
   little filament is purged, and the face comes out smooth. An AMS holds four filaments, so make the part one of his
   four colors, or leave out the gray (his hat band is then black).
2. **Raised, one color**: a `-lines` file, 0.6 mm high, on the top face. Works with no AMS; a color change at that layer
   makes him stand out.
3. **Engraved, one color**: a `-lines` file, 0.6 mm deep, on a top or bed face. On a wall, keep at least 1.2 mm behind it.

## In 3D Builds (Partdown)
Copy the art to `project/` with `_` for `-` and `.txt` added: `project/goose_head.svg.txt`. One color:

```
sketch goose_plan on lid.top { shape = import("goose_head_lines.svg", height: 30 mm, at: [0, 0]) }
goose = extrude(goose_plan, 0.6 mm)      // or: goose = cut(goose_plan, 0.6 mm)
```

Flush color takes a pocket in the part, and one part for each color with `import(..., color: "#fffdf5")`, each
`made by print(multicolor: true)`. `color:` keeps every color placed as in the whole drawing, so they line up. All of
them need the same `height:` and `at:`. `example/` is a complete, tested design (a keyring tag, and its print file
`goose-tag.3mf`): copy its `goose_*.part` files and the pocket in `tag.part`. The "separate pieces" warnings on the
color parts are expected. Set `print_bed` to the goose's face.

## In other tools
OpenSCAD, CadQuery, Blender and Fusion import the SVG files at their size in mm. Bambu Studio adds one to a finished
model without any CAD: right-click the model, Add part, SVG; use a `-lines` file.

## Check before handing over
He reads the right way round from outside, the eyes and nostril survive in the slicer's preview, the color parts don't
overlap, every part is watertight, and the filament count is within the AMS. Show the owner a picture of him in place.
