# The Representative of Humanity

Rudolf Steiner and Edith Maryon · Dornach · Elm  
First Goetheanum, OAM House · A full-scale digital reconstruction from photographs

## See the group

Find **The Representative of Humanity** beside the OAM House project. Open **Representative.blend** in Blender 4.2 or later. Drag with the middle mouse button to turn the group. **Numpad .** frames the selection. The solid viewport shows the broad wood colour and cuts. **F12** renders the finer grain and tool marks under the studio lights. Move the playhead to a numbered frame to choose a camera. The twelve frames are still views.

| Frame | Study | Frame | Study |
| --- | --- | --- | --- |
| 1 | Full group | 7 | The Spirit of World Humour |
| 2 | Front elevation, without perspective | 8 | The broken wing and falling Lucifer |
| 3 | Three-quarter view from the left | 9 | Ahriman under the shelf of rock |
| 4 | The central figure and both gestures | 10 | The figures at the left |
| 5 | The asymmetric face | 11 | The depth of the right flank |
| 6 | The face in profile | 12 | The raised left hand |

The origin is on the floor. The sculpture is a single editable surface, **9.70 m high**. In **Edit Mode**, deselect with **Alt + A**, open **Object Data Properties → Vertex Groups**, choose one of 23 named regions and click **Select**. The groups follow the wood across joins. **Alt + H** in Object Mode reveals the studio, lights and cameras. The elm texture is packed into the file. It needs no add-ons or linked assets.

**Representative.glb** is the lighter, full-size interchange copy with normals and vertex colour. Its colour carries the broad grain and recess shadows. The detailed wood material, studio and named selections belong to the Blender master.

## Find it in the house

Open the current Godot project and press **G** during loading. Press **E** at the entrance model, then **5** to study the sculpture. Use **A** and **D** to move between the eighteen views, the wheel to zoom, **H** to hide the caption and **Esc** to walk again. You can walk up either flight beside the lectern and approach the group directly.

**Compare the two settings.** In study mode press **1**, then **A** twice. The empty niche corresponds to the [pre-fire photograph, plate 62](https://rsarchive.org/Lectures/GA288/images/288_62.webp). Press **D** to place the group in it. The camera stays still.

The group was intended for this stage. It was still in the workshop at the time of the fire. The [surviving original](https://goetheanum.ch/en/campus/permanent-exhibitions) is on display in the second Goetheanum. Its placement here is a reconstruction of an intention.

## What the photographs tell us

The [Goetheanum’s account of the group](https://goetheanum.ch/de/nachrichten/die-figurengruppe-der-menscheitsrepraesentant-im-goetheanum) and [measurement sheet](https://m-schnur-verlag.de/menschheitsrepraesentant/kalegende.pdf) inform the scale. The [frontal photograph](https://anthrowiki.at/Datei:Menschheitsrepr%C3%A4sentant.jpg) sets the main landmarks. Compare the wing openings, horizontal ledge and stance with the [present installation](https://www.goetheanum.org/fileadmin/vk/9999_infos/BesuchInfo_DE.pdf#page=11). The widest part of the model spans about 5.09 m and its depth is about 2.76 m. Both are estimates.

| Detail | Photographic evidence | Decisions in the model |
| --- | --- | --- |
| Head and raised hand | [Historical studies in GA 292](https://rudolfsteinerelib.org/Download/Kunstgeschichte_als_Abbild_innerer_geistiger_Impulse_Teil_IV-Rudolf_Steiner-292.pdf#page=143), [front](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200010.jpg), [profile](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200011.jpg) and [hand](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200012.jpg) | The brows rise unequally. The side view guides the ridge of the nose and projection of the lips. Carved fingers curl about an open palm. |
| World Humour | [The face in colour](https://www.sixtina-verlag.de/menschheitsrepraesentant/humor.jpg) and [upper-left view](https://dasgoetheanum.com/wp-content/uploads/2024/04/Rucken_DSC9282_Wochenschrift_Das_Goetheanum_anthroposophie_Goetheanum.jpg) | The rock rolls into the brow, a pinched eye and an asymmetric mouth. The hands rest at different heights. |
| Rising pair | [First view](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200023.jpg), [second angle](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200024.jpg) and the [colour detail](https://www.sixtina-verlag.de/menschheitsrepraesentant/ahriman.jpg) | The upper chest fans into the hands. Below it the small hooked fingers and the return of the wing enclose separate openings. |
| Falling figure | [Study of the inverted head](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200018.jpg) and [photograph from below](https://dasgoetheanum.com/menschheitsrepraesentant-unter-der-lupe/) | The broken outer edge, spiral ribs, upside-down face and grip turn around the same shoulder. |
| Lower figure | [Head in profile](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200008.jpg), [lower group](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/slides/Sculpture%20by%20Rudolf%20Steiner%200002.jpg) and [the carved elm](https://www.sixtina-verlag.de/ch-menschheitsrepraesentant.htm) | The fluted wing rises from the sole. The face turns up under the ledge, with open spaces beneath the bent limbs. |

The [historical gallery](https://www.rudolfsteinerweb.com/galleries/Steiner_Sculpture/index.html) includes models and intermediate stages. Where these differ from the surviving carving, the later photographs guide the main silhouette. The width of undercuts, the back, hidden finger surfaces and the timber inside the rock are inferred. Grain, plank joints, lighting and individual chisel strokes have been modelled to convey the material. The result is an interpretation, with no survey data for those hidden surfaces.

## Woodwork in the hall

The two spaces share a building method but use different column profiles. For each of the seven auditorium capitals, seven bases and six stage capitals, [drums.py](drums.py) builds one sector. Five copies form a complete drum. The profile controls whether a lip is continuous, knife-edged or eased. The sectors follow [GA 288, plates 32–52 and 56–61](https://rsarchive.org/Lectures/GA288/English/SOL/19200404.html). See the [carved rings](../Architrave%20research.md) for the longer gestures connecting those heads.

The three heater fronts below the windows vary the motif on [plate 26](https://rsarchive.org/Lectures/GA288/images/288_26.webp). The [description of the different covers](https://rsarchive.org/Lectures/GA288/German/19200612.html) helps distinguish the upper wooden family from the concrete example. Their exact profiles remain uncertain.

The small exterior model at the west entrance draws on the plan and long section in [GA 289](https://rsarchive.org/Lectures/GA289/English/SOL/19210907.html) and the [exterior photographs, including the aerial view](https://www.rudolfsteinerweb.com/galleries/First_Goetheanum/Exterior/index.html). It stands at the transition between the present-day station and the historical interior.

## Editing the model

| Source | Edit here |
| --- | --- |
| [representative.py](representative.py) | Principal facial planes, ears, hair, hands, body and robe |
| [pair.py](pair.py), [humour.py](humour.py) | Left group, curls, wing, supporting arm and overhang |
| [fall.py](fall.py), [hollow.py](hollow.py) | Inverted figure, upper wing and figure in the lower recess |
| [block.py](block.py) | Sole, timber mass, rock and stepped shelf |
| [atelier.py](atelier.py), [group.py](group.py), [assembly.py](assembly.py) | Section profiles, joins, seam widths, stock dimensions and labels |
| [elm.py](elm.py), [finish.py](finish.py), [studio.py](studio.py) | Grain, relief, ambient shading and the Blender scene |
| [display.py](display.py), [sidelight.py](sidelight.py) | Lighter meshes, vertex colours, game lighting and the GLB |

The working elevation is 923 × 1440 units. X increases to the right and Y down the elevation. Positive Z projects toward the audience. One unit corresponds to 9.70 / 1397 metres. The conversion in [assembly.py](assembly.py) places the bearing plane at zero. Blender uses Z up, with the front pointing along negative Y. Godot and glTF use Y up and positive Z toward the audience. In the game [goetheanum_group.gd](../../rooms/goetheanum_group.gd) positions the carving on its own 107 mm support.

A union joins all the parts before the small chisel relief is added. Fairing is narrow on the brow and digits and broader at the shoulder and rock. Blender keeps sharp edges at turns above 30 degrees. Its **Heartwood** point colour includes wood tone and cavity shade. The fourth channel sets local tool pressure. Split normals preserve the cut edges in the lighter models. Both game meshes hold two coefficients for the broad raking lights in their UVs. The game can remove the group and the shadow on the niche together for the pre-fire comparison.

## Rebuilding from the project

The complete models and art are already generated. These instructions are for changing their geometry. From the OAM House folder, use Python 3.11, Godot 4.7.2 and Blender 4.2. The Python scripts use NumPy 1.26.4, SciPy 1.14.1, manifold3d 4.0.0, embreex 4.4.0.post1, trimesh 4.6.8, Pillow, Shapely 2.1.2 and mapbox-earcut 1.0.3. Blender runs its own included Python. Set **WORK** below to an empty working folder outside the project and create the five listed subfolders. Use the corresponding executable names or full paths on your system.

### Sculpture

```sh
mkdir -p WORK/body WORK/group WORK/light WORK/empty WORK/Studies
python tools/woodwork/elm.py WORK/group
python tools/woodwork/assembly.py WORK/body --segment 2.62
python tools/woodwork/finish.py WORK/body --ao 192
blender -b --factory-startup --python-exit-code 1 -P tools/woodwork/studio.py -- WORK/body WORK/Representative.blend
blender -b WORK/Representative.blend --python-exit-code 1 -P tools/woodwork/proof.py -- WORK/Studies --height 1080 --samples 6 --frames 1 5 7 9
python tools/woodwork/display.py WORK/group --stock WORK/body/block.npz
```

The check opens the saved file, verifies that each edge has two incident faces, checks for collapsed triangles and confirms the scale, attributes, packed grain and twelve cameras. The final command also writes **WORK/group/Representative.glb**. To use the new geometry in the game, run the following with the existing niche resource in place. These steps replace the group and its shadow in the project.

```sh
godot --headless --script tools/survey_niche.gd -- WORK/light
python tools/woodwork/sidelight.py WORK/group WORK/light
godot --headless --script tools/lamp_atlas.gd -- WORK/light recess
godot --headless --script tools/pack_timber.gd -- WORK/group group
```

### Hall and entrance model

Use a separate working folder for each mesh family. The final commands replace the corresponding native Godot resources.

```sh
mkdir -p WORK/drums WORK/shields WORK/maquette
python tools/woodwork/drums.py WORK/drums
python tools/woodwork/fenders.py WORK/shields
python tools/woodwork/maquette.py WORK/maquette
godot --headless --script tools/pack_timber.gd -- WORK/drums drums
godot --headless --script tools/pack_timber.gd -- WORK/shields shields
godot --headless --script tools/pack_timber.gd -- WORK/maquette maquette
```

After changing the architecture, measure the built hall. Floor and panelling use contact shading. A separate 20 cm lattice stores the amount and direction of shelter near the carving and seats. It omits the group so the empty niche remains available in the last two study views.

```sh
godot --headless --script tools/light_survey.gd -- WORK/light
python tools/woodwork/lamplight.py WORK/light --density 64 --samples 86
python tools/woodwork/lamplight.py WORK/light --walls --density 46 --samples 71
godot --headless --script tools/lamp_atlas.gd -- WORK/light deck panelling
godot --headless --script tools/light_survey.gd -- WORK/empty empty_niche
python tools/woodwork/sky.py WORK/empty --samples 112
godot --headless --script tools/lamp_atlas.gd -- WORK/empty sky
```

For the architecture, controls, glass and painted cupolas, see the [First Goetheanum guide](../../Goetheanum.md).
