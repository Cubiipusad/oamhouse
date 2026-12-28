# Mirror room

Walk through the ground-floor East Wing to the Mirror room opposite Keynote Hall. Face the mirror from the round carpet. **Q / E**, **[ / ]** or the **mouse wheel** immediately change and save your look. The plinth, label and reflection follow the selection. **F** opens the fitting panel for the three tailored suits.

| Suit | Shape | Starting finish |
| --- | --- | --- |
| Cascade · C1B | Slim waist, diagonal pleats, long asymmetric train and pointed shoes | Pearl, honey and a spire |
| Mantle · C1D | Long jacket, single contrast shoulder, vest and loafers | Peacock, graphite and a prism |
| Sash · C1E | Broad wrap, low hem, cuffed sleeves and lace-ups | Garnet, coffee and a forward-cut kite |

All seven characters have the same pair of luminous oval eyes. On each suit, choose Soft or Bright to set their glow. The old Clear setting maps to Soft. Each suit keeps its own build, crystal cut, eye brightness, cloth colour, facing, trousers and metal finish. The fourth plinth displays one of the original companions, Pearl, Graphite, Celadon or Champagne. Cycle in front of the mirror to revisit all four. Opening the fitting panel from an older look previews Cascade. Cancel to return to that companion.

## Fitting controls

| Action | Mouse | Keyboard |
| --- | --- | --- |
| Switch suit | Choose the name | Q / E |
| Change a detail | Select a button or swatch | Tab or ↑ / ↓ to focus, then ← / → |
| Turn | Drag beside the panel or use the two arrows | Hold A / D |
| Zoom | Scroll or choose Close-up | Space |
| Preview a greeting | Wave | Y |
| Reset this suit | Reset | R |
| Keep the changes | Save look | Enter or F |
| Discard the fitting | Close button | Esc |

Saving writes the chosen silhouette and the three sets of options to `user://identity.cfg` on this computer. Existing selections keep their original IDs. Individual fabric, build and crystal choices are local. Appearance has no effect on access credentials.

## Body and reflection

Look down while walking, sitting or riding to see your own sleeves, hands, trousers and shoes. Looking around while seated leaves the knees aligned with the seat. On swivel chairs, use A / D to turn the whole seat. The camera and collision capsule keep their standard height and size for every build. The four archived companions remain visible in the mirror.

The reflection uses an in-world camera. It never reads a webcam or records the glass. Only the visible part of the pane is rendered. The second camera stops while the glass is out of sight or the fitting camera is active.

- The silver surface is on layer 17 and is excluded from its reflected eye. The player eye hides layer 18, which holds the local crystal or the complete legacy companion. The jacket uses layer 1. Its first-person eye offset is applied only for its own wearer.
- A folded suit uses a 26-joint skeleton. Its jacket and crystal share the same rest transforms. The garment folds over the chair, and two-link leg posing keeps the feet at floor height. The original companions retain their 16-joint assemblies.
- `site.parts.wardrobe.get_meta("mirror")` returns the controller. Its `changed(index)` signal reports a saved silhouette. The original IDs are 0–3, with Cascade at 4, Mantle at 5 and Sash at 6.

```gdscript
var visitor = preload("res://rooms/wardrobe_actor.gd").new()
add_child(visitor)
visitor.fit(4)
# Supply the floor point, facing and velocity in world space each frame.
visitor.pose(delta, feet_position, yaw, pitch, velocity, seated, airborne)
visitor.wave() # Call once to begin a greeting.
```

`pose` uses seconds, metres and radians. Rest faces −Z. The optional final argument after `airborne` turns the crystal relative to the body while seated.

## Rebuilding the assets

Godot reads the packed meshes in `art/identity` directly. To edit the new garments and crystal cuts, change `tools/wardrobe_folds.cjs` and run these commands from the project directory with Node and Godot 4.7 available.

```powershell
$drafts = Join-Path $env:TEMP "oam-wardrobe"
node tools/wardrobe_folds.cjs $drafts
godot --headless --script tools/wardrobe_folds.gd -- $drafts
```

For the archived companions the corresponding pair is `tools/wardrobe_cut.cjs` and `tools/wardrobe_pack.gd`.

## Testing the room

```powershell
godot --headless --script review/wardrobe_folds.gd
godot --headless --script review/wardrobe_room.gd
godot --headless --script review/wardrobe_seats.gd -- $drafts folds
godot --headless --fixed-fps 60 --script review/wardrobe_walk.gd
godot --headless --fixed-fps 60 --script review/wardrobe_tailor.gd -- $drafts travel
```

To capture images, use a graphical Godot session with a separate output directory. The doorway test samples the glass through the open door over 96 frames. The photographic test uses a second, local demonstration figure.

```powershell
godot --windowed --fixed-fps 60 --script review/wardrobe_folds.gd -- $drafts full
godot --windowed --fixed-fps 60 --script review/wardrobe_tailor.gd -- $drafts full travel
godot --windowed --fixed-fps 60 --script review/wardrobe_tailor.gd -- $drafts edges
godot --windowed --fixed-fps 60 --script review/wardrobe_photo.gd -- $drafts
godot --windowed --fixed-fps 60 --script review/wardrobe_door.gd -- $drafts
godot --windowed --fixed-fps 60 --script review/wardrobe_door.gd -- $drafts fast
```
