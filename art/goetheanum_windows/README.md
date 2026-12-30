# Source plates for the nine Goetheanum windows

The JPEG files are unchanged copies of the [nine AnthroWiki triptychs](https://en.anthro.wiki/The_glass_windows_of_the_first_Goetheanum), uploaded by **Odyssee** on 5–6 June 2022. Each file page displays [Creative Commons Attribution–NonCommercial–ShareAlike 4.0 International](https://creativecommons.org/licenses/by-nc-sa/4.0/). The adapted window atlas `art/goetheanum_etch.res` is offered under the same terms. Retain this credit and the licence link when sharing the plates or the adapted textures. Commercial use requires independent rights clearance.

The designs are by Rudolf Steiner. Assia Turgenieff prepared a suite of etched plates after Steiner’s original drawings. For context see [Gudrun D. Gundersen’s account of the window prints](https://www.gudrun-gundersen.de/onewebmedia/Buch%201%20Die%20Farbigen%20Fenster%20des%20Goetheanum%20-%20Gudrun%20D.%20Gundersen%20-%20Komplett%20S%203-159%20DIN%20A4.pdf#page=19). The uploader does not identify the specific print edition. The first building's glass was lost in the fire. These are reproductions of the compositions in triptych format. The source pages give no separate public-domain declaration for their scans.

| Source and file history | Side | Original dimensions |
| --- | --- | --- |
| [Goetheanum1_Red_West_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Red_West_Window.jpg&oldid=10502) | West | 1024 × 796 |
| [Goetheanum1_Green_North_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Green_North_Window.jpg&oldid=10513) | North | 935 × 1024 |
| [Goetheanum1_Green_South_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Green_South_Window.jpg&oldid=10514) | South | 937 × 1024 |
| [Goetheanum1_Blue_North_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Blue_North_Window.jpg&oldid=10511) | North | 933 × 1024 |
| [Goetheanum1_Blue_South_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Blue_South_Window.jpg&oldid=10512) | South | 947 × 1024 |
| [Goetheanum1_Violet_North_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Violet_North_Window.jpg&oldid=10517) | North | 931 × 1024 |
| [Goetheanum1_Violet_South_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Violet_South_Window.jpg&oldid=10518) | South | 924 × 1024 |
| [Goetheanum1_Pink_North_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Pink_North_Window.jpg&oldid=10515) | North | 919 × 1024 |
| [Goetheanum1_Pink_South_Window.jpg](https://en.anthro.wiki/index.php?title=File:Goetheanum1_Pink_South_Window.jpg&oldid=10516) | South | 936 × 1024 |

The importer `tools/goetheanum_engrave.gd` selects a high-contrast channel per print, maps the tonal range to light transmission, resamples each plate into a 2048-pixel square cell with Godot’s Lanczos filter and builds mipmaps. Each glass surface samples its original cell. Its two jambs and curved head are registered independently to the print. The printed captions remain below the sill. Enlargement does not recover lost detail.

## What survives and what is reconstructed

The linework here comes from the prints above. Photographs of the installed glass show several differences in the execution. For instance, the modelling of the red face is darker in [the 1914–15 central light photographed in GA 289, fig. 109](https://rsarchive.org/Lectures/GA289/images/289-109.webp), and the archer differs from the figure in the blue print. The prints remain intact. The photographic evidence guides the joinery, colour and transmission.

- [GA 286, editorial note to p. 137, pp. 242–43](https://steiner.wiki/GA_286) gives average sizes for the auditorium. The six full-height middle lights here measure 1.40 by 4.00 m. The sixteen wings are 0.70 by 3.70 m. The two green centres follow the shorter proportions visible above the doors.
- [GA 289, fig. 28](https://rsarchive.org/Lectures/GA289/images/289-028.webp) and [fig. 29](https://rsarchive.org/Lectures/GA289/images/289-029.webp) show the doorway under the green centre and the common arch recessed into the continuous wall. [GA 288, section 21](https://rsarchive.org/Lectures/GA288/images/288_21.webp) guides the level line of sills over the raked aisle. The common sill elevation of 1.96 m above the entrance floor, recess depth of 0.39 m, door outlines, arch radii and timber sections are estimates.
- [Gundersen, appendix 2, figs. 77–86, printed pp. 140–149](https://www.gudrun-gundersen.de/onewebmedia/Buch%201%20Die%20Farbigen%20Fenster%20des%20Goetheanum%20-%20Gudrun%20D.%20Gundersen%20-%20Komplett%20S%203-159%20DIN%20A4.pdf#page=138) illustrates the nine installed compositions. The middle of the entrance window rises across the sill. Each green centre has its own short, curved sill. The red opening is fitted to the model’s beech vault. The auditorium dimensions above apply only to the side lights.
- [Fäth, *Rudolf Steiner Design*, p. 36](https://kops.uni-konstanz.de/bitstreams/0de6d5e8-7334-4191-a070-4f8ff3552c1a/download#page=36) illustrates a lock with a rectangular bow and deep case. It is a design by Steiner. I could not confirm the exact hardware fitted to these doors. The scale, patina and use of this design here are interpretations. Both leaves stay closed at the edge of the model.

## Light and orientation

Stand in the auditorium facing the stage. North is on your left and south is on your right. The red triptych faces west behind you, over the way back to the entrance gallery.

| From the organ towards the stage | Checks against photographs of the installed glass |
| --- | --- |
| Green | [Fig. 110](https://rsarchive.org/Lectures/GA289/images/289-110.webp). Look for the staff in the left wing of the north window. The middle panel stops over the arched door on both sides. |
| Blue | [Fig. 111](https://rsarchive.org/Lectures/GA289/images/289-111.webp). The curved planetary edge lies at the lower left of the south centre. |
| Violet | [Fig. 112](https://rsarchive.org/Lectures/GA289/images/289-112.webp). The luminous disc is in the left wing of the south window and the wavy lines are on the right. |
| Peach blossom | [Fig. 113](https://rsarchive.org/Lectures/GA289/images/289-113.webp). The portal is on the left and the head on the right of the south window, as described in [Steiner’s August 1921 tour](https://rsarchive.org/Lectures/GA289/English/SOL/19210825.html). |

[GA 288, 12 June 1920](https://rsarchive.org/Lectures/GA288/German/19200612.html) describes how depth of grinding determines the light. [GEMS Letter 12, p. 36](https://secure.anthroposophy.org/np/viewDocument?id=4028894a95dee23d0195e85b4f66001b&orgId=anthroposophy#page=36) reports approximately 15 mm thick glass. The shader traces a view-dependent offset through a virtual 15 mm slab. It uses the tone of the engraving to vary absorption and reflection across a single glass colour. The effective depth of the marks, index of refraction, incident light and colour values are rendering choices. The reproductions vary in exposure and hue. Even the hue of the blue south window differs between fig. 111 and Gundersen’s fig. 82. The diffuse patches on the floor follow all three openings and the slope of the aisle. Their direction is an artistic approximation.

## Inspecting the model

From the OAM House folder run the review with a writable destination and a graphics device.

```sh
godot --script review/goetheanum.gd -- "C:/Temp/glass-review" window_0 window_1 window_2 window_3 window_4 window_5 window_6 window_7 window_8 window_latch green windows cast
```

The numbered views follow the table of source plates above. `green` is the view from the hall floor. `windows` looks down the aisle, showing the depth of the openings. `cast` checks the light on the raked floor.

No affiliation or endorsement by the source archive, artist’s estate or publisher is implied.
