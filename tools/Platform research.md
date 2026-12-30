# Reconstructing the First Goetheanum platform

These notes distinguish the surviving evidence from decisions made to fit a walkable reconstruction. In the game, the east end lies along negative Z. The visitor enters the hall through the western bay beneath the organ.

## Chairs and aisles

I measured the two blocks in the [plan of the auditorium floor](https://commons.wikimedia.org/wiki/File:Erstes_Goetheanum_-_Riss_des_Saalgeschosses.jpg). There are 25 staggered ranks on each side. My reading of this particular drawing gives 448 seats on one side and 450 on the other. The difference is in the third row from the front. I retained it. The count of 898 refers to the model. Other accounts give approximate capacities, including [Steiner’s lecture of 4 April 1920](https://rsarchive.org/Lectures/GA288/English/SOL/19200404.html) and the [historical tour of the interior](https://erste.goetheanum.org/goetheanumbau/rundgang/erstesginnen.html).

The rows look straight at first. They follow a shallow arc that turns sharply into each pocket between columns. Measuring the centres on the drawing gave a ratio of about 7.3 units across a seat to 12 between rows. The installed reconstruction uses 477 mm spacing, a pitch of 778 mm and the existing 1 in 10 rake. I allowed a small adjustment to the plan at the bases of the columns and introduced tapered side boards at the tight bends.

Reinhold Johann Fäth, [*Rudolf Steiner Design*, Konstanz, 2004, pp. 134–137](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=135), compares two prototypes and an organ photograph. The back seen in the installed rows has a straight top and two clipped shoulders. Their 36 degree turns come from the upper part of a regular decagon. I used the second prototype for the dished seat, raked back, wooden arm boards, narrowed legs and rear crosspiece. The profile dimensions and small edge bevels are estimates.

Seats are numbered left to right as seen looking toward the stage. The solid back boards guide a walking visitor along each row. The seat pans remain passable to account for the width of the game’s circular walking capsule. A route out of a seat follows the two arcs to the central passage, then resumes ordinary routing.

## Organ and curtains

The [west gallery under construction](https://rsarchive.org/Lectures/GA288/images/288_29.webp) establishes the sweep of the apron above the doorway. The [organ case model](https://rsarchive.org/Lectures/GA288/images/288_30.webp) shows five pipe fields, the raised centre and a folded canopy. The [photograph of the installed case](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=136) gives more detail on the return above the shorter banks of pipes. The model includes individual tapered feet, mouth openings and rolled rims. The curved grilles below the two outer banks are visible on the earlier model. The 43 visible pipe faces, depth of the case and two manuals are interpretations. The console is a visual detail.

The view of the [east stage](https://erste.goetheanum.org/building/tour/photos/buehne.jpg) and the [paired views in the historical gallery](https://kennethmdouglass.com/ssdl/library/galleries/goetheanum/index.html) show the tight fan of diagonal pleats. The two inner edges are pulled back to the last pair of columns. Each reconstructed sheet has eighteen continuous folds that narrow into a vertical gather. The rolled hems, retaining bands and cords are an interpretation of how these large panels could stay under tension. The fold count and pale warm tint are estimates from monochrome photographs. A coloured curtain design survives from 1914. The [study by Weigert, note 6](https://vidarasen.camphill.no/getfile.php/136984-1565700236/Vidar%C3%A5sen/Verksteder/Malerverksted/arkiv/weigert_goetheanum-vorhang_2016.pdf) discusses its subsequent history. I have kept the photographed unpatterned appearance.

## Rostrum and the twelve column seats

The [archival front view of the rostrum](https://rsarchive.org/Lectures/GA288/images/288_66.webp) shows a faceted support projecting from the stage. Fäth [pp. 149–152](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=151) reproduces the clay study and views of the full-size copy in the second building. The copy measures approximately 3.32 m wide by 2.13 m deep and 2.60 m high, with a 750 mm standing platform. The reconstruction keeps those principal dimensions. The cut wings return over the ends of two small flights. The central tongue widens into the speaking shelf. The horizontal courses and irregular shallow cuts are generated surface details, without photographic textures taken from the source images.

The lectern sits at local (0, −1.32, −52.96) on the raised stage. Six broad treads lead up to the platform. Visitors can walk past either side and take either of the two short flights to the recessed landing. The broad tread count and dimensions of the apron beneath the desk are inferred from the photograph and the depth available at the crossing.

The [six surviving model studies on pp. 146–147](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=146) show a sequence of triangular, square and pentagonal posts returning in reverse order. The [sketch of the Greek seat](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=140) and the [Egyptian sketch](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=143) clarify the pentagon and the two opposing triangles. The approximate scale of the low seats comes from [the person beside the last column on p. 138](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=138) and the installation study on p. 151. These heights describe the reconstruction.

| Pair from curtain | Timber | Crown | Start of shaft |
| --- | --- | ---: | ---: |
| 1 | Birch | 2.076 m | 1.822 m |
| 2 | Maple | 2.088 m | 1.698 m |
| 3 | Elm | 2.281 m | 1.304 m |
| 4 | Oak | 2.273 m | 1.813 m |
| 5 | Cherry | 1.763 m | 1.536 m |
| 6 | Ash | 1.873 m | 1.415 m |

The last two seats turn outwards by about 14 degrees from the radius. This preserves 4.83 m between their inner corners for the proposed group sculpture. This is a deliberate accommodation of the installation in the game.

## Rebuilding and checking

Run the following from the Godot project folder. Use a clean directory for the intermediate meshes.

```sh
node tools/goetheanum_fittings.cjs <mesh-directory>
godot --headless --script tools/goetheanum_pack.gd -- <mesh-directory>
godot --headless --fixed-fps 60 --script review/goetheanum_walk.gd -- all_rows
godot --script review/goetheanum.gd -- <output-directory> hall rank plat_l plat_r curtain stage rostrum plate66 lectern speaker podium stepline choir organ_case plate136 throne_1 throne_2 throne_3 throne_4 throne_5 throne_6 throne_east
```

The walking review checks both rostrum flights and both outer aisles. With `all_rows`, it also visits every audience seat position and follows the way out of each of the 50 half rows. It checks chair footprints against one another, the assumed column envelope and the 4.65 m width reserved for the group. The current minimum clearances are about 12 mm between neighbouring chairs, 109 mm to the column envelopes and 90 mm at each side of the reserved footprint.
