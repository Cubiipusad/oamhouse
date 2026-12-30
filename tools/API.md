# Working on OAM House

## Run and edit

Open `project.godot` with Godot 4.7.2, using Forward+. Play the main scene with F5. The project uses GDScript and committed assets. It has no runtime add-ons, network requirement or external service dependencies.

The scene `house.tscn` holds the root and its script. While the loading screen is up, `campus.gd` builds the shared spaces, four lifts, the train and the rooms. In a running editor session, use the **Remote** scene tree to inspect the generated world. Edit the source generators to make permanent changes.

## Display content

The root emits `building_ready` once the geometry, display registry, player and controls exist. A local display adapter can wait for that signal and publish a Texture2D or a SubViewportTexture. The caller supplies all content and determines its own refresh rate.

```gdscript
func put_in_office(office_texture: Texture2D):
    var house = get_tree().current_scene
    if not house.loaded:
        await house.building_ready
    var displays = house.information
    var keys = displays.list_screens("office")
    if not keys.is_empty():
        displays.publish(keys[0], office_texture)
```

- `information.list_screens()` lists all 378 keys in this edition. A room ID filters that list.
- `information.screens[key]` is a Marker3D with metadata for `endpoint`, `category`, `room_id` and `face_size`. Dimensions are in metres. Keys use the form `room/category/number`. The number is the registration order within that room and category.
- `information.publish(key, null)` restores the authored image. A missing key returns false.
- `information.room_entered(room_id)` and `information.display_changed(key)` are signals. The marker nodes are also in the group `oam_displays`.
- The keynote screen uses `keynote/panorama/01` and its curved shader. `atlas/map/01` points to the central 2:1 map plane. The two charts are `atlas/chart/01` and `atlas/chart/02`. The nine `oam_atlas_pins` markers carry `city`, `latitude` and `longitude` metadata.
- 286 of these endpoints in 49 rooms are interactive. The `stations` subset of `screens` holds the terminal markers. When adding a display, set its actual size, keep local +Z toward the viewer and place it within reach of clear floor or a working seat. The moving Keynote lectern uses a marker attached to its carriage. `review/desk_reach.gd` audits approach positions and sightlines.
- A direct `publish` call is local to one process. Reserve it for public material. Private document text uses the separate desk camera and a private render layer. For new CCTV, relay or reflection cameras, exclude layer 20.
- `workplace.gd` handles input on the physical screen. `filing.gd` validates and stores revisions on the host and filters responses by role, department and station. Keep new fields out of shared packets unless intended for all visitors. `programme.gd` publishes the current slide or alert, chooses an aspect ratio for each display and restores the old feed on exit.
- `visit_link.gd` handles the direct TLS session. `visitors.gd` handles invitations, membership, roster, motion and appearance updates. `shared_motion.gd` coordinates scene controllers on the host. Never use client-provided roles, file paths or executable content. Location is a simulation rule and must remain separate from real organisation identity checks.

## Plan and geometry

`plan.gd` stores room IDs, titles, public access, floor levels, door centres, lift locations and the destinations inside each suite. `interior.gd` maps the 30 main rooms to three builders, creates the shells and defines the overall sizes. The central spaces have dedicated builders in `rooms/rotunda.gd`, `rooms/court.gd`, `rooms/garden.gd` and `rooms/promenade.gd`.

Use metres with +Y up. A typical room has its origin at the middle of the floor. Its entry is on the +Z face and the visitor looks towards −Z. A positive quarter turn around Y takes +Z towards +X. A mesh face or sign points towards +Z by default. Room groups compose local transforms. The gardens instead use the top landing of the station stair as their origin.

`build.gd` is the architectural toolkit. A space starts with `init(width, depth, height)`. Add meshes, lights, colliders, seat points and screen anchors, then call `finish()`. The builder batches repeated static geometry as MultiMeshes. Set solid to true only for shapes that should block movement. Use a simple invisible slope collider behind visible stair treads. A moving assembly with world-space texture mapping should call `anchor_materials()` after finishing.

| Operation | Use |
| --- | --- |
| `group(position, yaw)` | Local coordinate system |
| `box(position, size, material, yaw, solid, bevel)` | Centred rectangular part with optional rounded edges |
| `cyl(position, radius, height, material, solid, segments, top_radius)` | Vertical cylinder or truncated cone |
| `arc(position, inner, outer, height, start, end, material, solid)` | Annular segment with X equal to sin of the angle times radius |
| `quad(position, width, height, material, rotation)` | Plane for a facade, custom map or screen |
| `seat(position, yaw)` | Seated camera anchor at floor level facing +Z before rotation |
| `light` and `spot` | Register lights for house and local brightness control |

The material names `stone`, `tile`, `ivory`, `chrome`, `bronze` and `brass` carry the main palette. `veneer` is the dark walnut accent. The older internal material name `walnut` now points at pale ash. The shared doorway profiles and spacing of the physical floor tracks live in `detail.gd`. The guidance ribbon uses the same dimensions through `inlay.gd`.

## Adding a room

1. Choose an ID, size and builder in `interior.gd`. Reserve its width and depth on a floor in `plan.gd`, including the adjoining wall thickness and headroom. Check clearances against rooms on neighbouring levels.
2. Add its title and access rule. A wing room in `ROWS` gets a hallway opening, threshold, directory entry and path node automatically. A room reached off another space needs a separate door link in `guidance.gd`.
3. Place furniture in local coordinates. Use the real walkable entrance, add clearance around chairs, and register the displays through the builder. Private subdivisions can add destinations using `SUITES`.
4. Review the room from its doorway and a seated position. Update the gallery views and the checks if the shape of the room or its public name changes.

## Verification and export

Use the Godot console executable from the project root. In PowerShell set `GODOT_BIN` to a full executable path or let `tools/engine.ps1` find Godot.

```powershell
.\tools\engine.ps1 --headless --import
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/walkthrough.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/drive.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/clearance.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/system.gd
.\tools\engine.ps1 --resolution 1536x960 --fixed-fps 45 --script review/gallery.gd
.\tools\engine.ps1 --resolution 1536x960 --fixed-fps 45 --script review/screens.gd -- album
.\tools\engine.ps1 --headless --script review/proofs.gd
```

The first two visual scripts populate the numbered PNGs in `Current views`. The last creates WebP previews and contact sheets. The source archive includes the offline viewer and reduced-size previews. Generate the PNGs to enable full-resolution viewing from that archive. Projects opened from the full folder already have all views.

The display check exercises publication and reset on every registered surface. The clearance check samples selected routes against static architecture. Dynamic doors and moving floors are covered separately in the interactive walkthrough and transport checks. The review and tools folders have `.gdignore` markers and are excluded from the playable build.

## Packaging and testing Edition 06

Use Godot 4.7.2 with matching Windows and Linux export templates and Python 3.11 or newer. Both presets embed the project in the executable. No signing credentials or player records belong in the project folder. The source backup intentionally omits the exported executables.

From the project directory on Windows, with `GODOT_BIN` pointing to the Godot console executable, run the following commands.

```powershell
.\tools\engine.ps1 --headless --import
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/filing.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/visit_link.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/shared_motion.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/desk_reach.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/workstations.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/station_profiles.gd
.\tools\engine.ps1 --headless --fixed-fps 60 --script review/on_air.gd
.\tools\engine.ps1 --headless --script tools/notices.gd
.\tools\engine.ps1 --headless --export-release "Windows Desktop" "Windows/OAM House 6.exe"
.\tools\engine.ps1 --headless --export-release Linux "Linux/OAM House 6.x86_64"
python tools/test_visit.py
python tools/package.py
python tools/package.py --check
```

For physical mouse and keyboard coverage run `review/interaction.gd` with a rendering driver and a fixed frame rate of 60. For screenshots run `review/workstations.gd` or `review/on_air.gd` with a rendering driver and pass an existing output directory after `--`. The multiplayer test uses two editor processes on loopback with temporary profiles. Each runs the embedded project from a different release via `--main-pack`. This exercises the exported game data on one operating system. Also launch the extracted executable on each target OS to check the native runtime.

The packager writes `OAM House releases/Edition 06` beside the project by default. Set `--out` for a different folder. Each archive includes the executable, first-visit instructions, the work guide, and notices. The packager checks the headers, embedded pack, contents, hashes and Linux permissions. Pass `--verify-to` with an empty scratch directory to retain extracted copies for further checks.

The optional generators in this folder are for rebuilding art. The final meshes, images and shaders are already included. The original OAM SVG and the derived bevelled relief are both in `art`. The Natural Earth source and channel layout are documented in `suites_geodata.py`.

## Walkthrough film

The optional camera script records the live scenes, interlock, guidance and train with a fixed time step. From the project folder, choose an empty temporary directory outside the Godot project with at least 2 GB available. The following PowerShell example uses Godot 4.7.2 and FFmpeg 7 with libx264.

```powershell
$take = Join-Path $env:TEMP ("OAM-" + [guid]::NewGuid().ToString("N"))
.\tools\engine.ps1 --resolution 1920x1080 --disable-vsync --fixed-fps 30 --script review/tour.gd -- $take frames
.\tools\film.ps1 -Frames $take
```

The encoder checks the sequence, writes a silent 1080p MP4 with chapters and decodes it once for validation. Use `-FFmpeg` for a specific encoder path or `-Output` to save a separate take. It refuses to overwrite an existing movie. The gallery detects `Windows/OAM House 2 walkthrough.mp4` when present. To change shot lengths, update the frame numbers in `tools/tour.ffmetadata` and the chapter list in `Current views/index.html`.

For a short framing review, use a separate empty directory, change the resolution to `768x432`, set `--fixed-fps 6` and replace `frames` with `proof`. Run `.\tools\engine.ps1 --headless --script review/contact.gd -- $take` against that directory to build contact sheets.
