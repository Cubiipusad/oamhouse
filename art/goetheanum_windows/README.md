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

The importer `tools/goetheanum_engrave.gd` selects a high-contrast channel per print, maps the tonal range to light transmission, resamples each plate into a 2048-pixel square cell with Godot’s Lanczos filter and builds mipmaps. The runtime mesh restores the printed proportions, compensates for small skew in the scans and places the frame around the image field so the printed captions remain below the sill. A single hue colours each triptych. The painterly marks are the lines in the prints. Enlargement does not recover lost detail.

No affiliation or endorsement by the source archive, artist’s estate or publisher is implied.
