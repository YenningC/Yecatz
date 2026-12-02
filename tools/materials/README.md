# Diamond pavé source material

`diamond-pave.png` was generated with the built-in image-generation tool for Yecatz's jewel mask. It is a material atlas, not a replacement character. `../generate_jewel_mask.swift` fits it to the existing front, blink and entry sprites, preserving the original head/ear silhouette, body and clothing.

The generator exports full-resolution mask and erase layers, plus 12 compact glint frames (180×220 or 720×220) in `Assets/Wardrobe`. The app displays the glints over 2.4 seconds. The older Python clothing generator leaves these assets untouched.

From the repository root, using a compatible macOS SDK (set `SDKROOT` if required):

```sh
scratch="$(mktemp -d)"
xcrun swiftc -O -module-cache-path "$scratch/modules" -sdk "${SDKROOT:-$(xcrun --sdk macosx --show-sdk-path)}" tools/generate_jewel_mask.swift -o "$scratch/generate-jewel"
"$scratch/generate-jewel"
```

## Image-generation prompt

Create a seamless square material texture atlas for a pixel-art video game character's close-fitting full-head diamond balaclava. Only the material surface, no head, no face, no object, no text, no borders. Orthographic flat view filled edge to edge with densely micro-pavé set real faceted clear diamonds in cool platinum silver settings. Luxurious fine-cut crystal, icy silver, pale steel blue subtle reflections, bright white scattered glints and tiny charcoal crevices. Irregular staggered small diamond facets in a dense interlocking pavé mosaic, no large unadorned areas, no checkerboard squares, no polka dots, no regular square studs. Handcrafted crisp pixel art at an apparent 192x192 pixel logical grid, rendered with hard nearest-neighbor pixels. Small jewels about 5-9 logical pixels across. Texture contains varied local light/dark facets but even overall illumination, no global vignette or directional gradient; lighting on the character will be added later. Refined editorial jewelry material, not noisy TV static. Opaque, full texture across canvas.
