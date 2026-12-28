# Mirror room

Follow **Ground floor → East Wing → Mirror room**, opposite Keynote hall. Cross the threshold, face the full-height mirror and step onto the round carpet. Press **Q / E**, **[ / ]**, or turn the **mouse wheel**. The lit plinth, nameplate and reflection change together. Move closer to study the mechanism or sit on one of the benches beside the door.

| Companion | Form and motion |
| --- | --- |
| Pearl | Suspended porcelain hull with two articulated sails, a copper iris and a travelling turquoise optic |
| Graphite | Steel monitor with luminous bars, sprung antennae and a retractable wheel |
| Celadon | Tufted moss felt with folded leaves, stitched seams and a tail of polished seeds |
| Champagne | An instrument with a luminous crystal and independent nested meridian rings |

The choice is stored as a number in `user://identity.cfg`. Changing appearance does not grant access to restricted areas. The room uses an in-game camera. It does not use a webcam or record the reflection.

## Character system

Each original model has 16 pivot joints, animated at runtime. In motion the machines lean into a turn, hover or roll. A greeting opens Pearl’s sails, tips the antennae on Graphite, flutters Celadon’s fins and rocks the rings of Champagne. When seated, the silhouette contracts to fit a single seat. The navigation camera stays at a standard eye height across all four choices.

The world origin for an avatar is on the floor. A seated avatar uses the floor point below the seat. Other players can share a transform, movement and appearance index without transferring model files.

```gdscript
var visitor = preload("res://rooms/wardrobe_actor.gd").new()
add_child(visitor)
visitor.fit(2)
# Each frame, supply positions and velocities in world coordinates.
visitor.pose(delta, feet_position, yaw, pitch, velocity, seated, airborne)
# On a greeting event, play one wave while continuing to update the pose.
visitor.wave()
```

- `fit(index)` accepts 0–3. `selection` is the active integer. Calling it with the same index retains the rig.
- `pose` takes seconds, metres and radians. The resting forward axis is −Z. The final airborne flag is optional.
- `site.parts.wardrobe.get_meta("mirror")` is the local controller. Its `changed(index)` signal reports an appearance selection.
- Visibility layer 17 contains the silver surface. Layer 18 contains the local body. The normal player camera hides layer 18, and the reflected camera hides layer 17. Remote bodies use layer 1.
- A cropped off-axis frustum follows the eye reflected through the pane. Moving closer dedicates the available render pixels to the visible part of the mirror. The extra viewport switches off when the pane is out of view.
- The studio exhibits use the same moving meshes as the four playable companions.

## Rebuilding and checking the models

The packed `.res` files are included in `art/identity`. Playing needs no modelling tools. To edit the profiles, colours or silhouettes, change `tools/wardrobe_cut.cjs`. From the project directory, regenerate the assets with Node and Godot 4.7. The example uses PowerShell and a temporary working directory.

```powershell
$drafts = Join-Path $env:TEMP "oam-wardrobe"
node tools/wardrobe_cut.cjs $drafts
godot --headless --script tools/wardrobe_pack.gd -- $drafts
godot --headless --script review/wardrobe_cast.gd
godot --headless --script review/wardrobe_room.gd
godot --headless --script review/wardrobe_seats.gd
godot --headless --fixed-fps 60 --script review/wardrobe_walk.gd
```

The rendered proofs accept an output directory after `--`. Use `review/wardrobe_cast.gd -- $drafts all full` for the character sheet, `review/wardrobe_room.gd -- $drafts` for a standalone mirror check, `review/wardrobe_seats.gd -- $drafts full` for seat fit and articulation, or `--fixed-fps 60 --script review/wardrobe_photo.gd -- $drafts` for views inside the complete building. The second visitor in the photographic proof is a local demonstration instance to test the shared reflection.
