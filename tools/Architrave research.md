# The carved rings of the First Goetheanum

The architraves in the game are four original models. A long ring sits over the fourteen auditorium columns, a smaller one over the twelve stage columns. A carved bridge joins their lower edges above the curtains. A separate timber wall returns from the underside of the easternmost bay behind the Group.

## Reading the photographs

The most useful series was [the illustrated lecture of 24 January 1920, GA 288](https://rsarchive.org/Lectures/GA288/English/SOL/19200124.html). I treated the span between each successive pair of columns as a unit. The course of each cut was drawn twice, once along each lip. I used the edges of the abaci for registration. [Steiner’s account of 4 April 1920](https://rsarchive.org/Lectures/GA288/English/SOL/19200404.html) and [the comparison of the two chambers on 29 June 1921](https://rsarchive.org/Lectures/GA289/English/SOL/19210629.html) help establish how the carved forms pass from bay to bay.

| Evidence | Features modelled | Review cameras |
| --- | --- | --- |
| GA 288 [31](https://rsarchive.org/Lectures/GA288/images/288_31.webp), [33](https://rsarchive.org/Lectures/GA288/images/288_33.webp), [35](https://rsarchive.org/Lectures/GA288/images/288_35.webp) | Stepped shoulders above the western organ, paired hollows, upright notch and first returning tip | `plate_31`, `plate_33`, `plate_35` |
| [37](https://rsarchive.org/Lectures/GA288/images/288_37.webp), [39](https://rsarchive.org/Lectures/GA288/images/288_39.webp), [41](https://rsarchive.org/Lectures/GA288/images/288_41.webp) | Bent hook, crossing branches, fork, squared shelf, cup and descending tongue | `plate_37`, `mars`, `plate_39`, `plate_41` |
| [43](https://rsarchive.org/Lectures/GA288/images/288_43.webp), [45](https://rsarchive.org/Lectures/GA288/images/288_45.webp), [53](https://rsarchive.org/Lectures/GA288/images/288_53.webp) | Deep hollow enclosing a hanging drop, upper wing and nested arches across the stage opening | `venus`, `plate_45`, `plate_53`, `hood` |
| [54](https://rsarchive.org/Lectures/GA288/images/288_54.webp), [55](https://rsarchive.org/Lectures/GA288/images/288_55.webp), [63](https://rsarchive.org/Lectures/GA288/images/288_63.webp), [64](https://rsarchive.org/Lectures/GA288/images/288_64.webp) | Eastern bays. Hanging folds, three tines, angular incisions, paired hollows and pointed central ribs | `minor_1` to `minor_5` |
| [62](https://rsarchive.org/Lectures/GA288/images/288_62.webp), [65](https://rsarchive.org/Lectures/GA288/images/288_65.webp), [east dome in colour](https://kennethmdouglass.com/ssdl/library/galleries/goetheanum-art/img/Goetheanum1-Dome.jpg), [second painted view](https://www.rudolfsteinerweb.com/galleries/Paintings/slides/Paintings%20by%20Rudolf%20Steiner%200023.jpg) | Central flat pentagon on a short stem. Two outward turning lips on each side. Asymmetrical synthesis on the underside | `minor_6`, `plate_62`, `pentagon`, `synthesis`, `east_seam` |

In the axial photographs the lips read almost horizontally, with the upper pair turning down and the lower pair turning up. The two [long views of the stage](https://kennethmdouglass.com/ssdl/library/galleries/goetheanum/index.html) helped check their height over the blank wall. Figure 65 shows a very different configuration with five pointed hollows and two unlike lateral forms. My interpretation places that motif overhead, immediately behind the pentagon. The exact rotation and depth of this carving remain uncertain.

The records are perspective photographs and illustrations. The geometry is a reconstruction. Depths, blind returns, the relationships of the two inner arches and the portions hidden by the drapery are inferred. The central rise above the proscenium is 2.27 m in the model. It meets the painted sphere along a shared curve. The rim directly above the eastern pentagon rises another 300 mm. Both dimensions were fitted to the game’s domes. No photographic pixels are baked onto the carvings.

## Rebuilding

Only the packed resources and the wood shader are needed at runtime. The development build used Python 3.11.9, NumPy 1.26.4, SciPy 1.14.1, Shapely 2.1.2 and embreex 4.4.0.post1. From the Godot project directory, supply an empty intermediate folder and a separate folder for the review images.

```sh
python tools/woodwork/architraves.py <mesh-directory> all --rays 96
godot --headless --script tools/goetheanum_pack.gd -- <mesh-directory>
godot --script review/goetheanum.gd -- <output-directory> plate_31 plate_33 plate_35 plate_37 mars plate_39 plate_41 plate_43 venus plate_45 plate_53 hood minor_1 minor_2 minor_3 minor_4 minor_5 minor_6 plate_62 pentagon synthesis east_seam dome_both
```

The builder joins the lips to a triangulated ground, checks edge pairing and winding below the hidden crown, splits normals at changes of plane and samples occlusion in the recesses. Timber grain runs with the arc on the face and turns onto the underside. A normal map is unnecessary for the shapes of the cuts. The development dependencies are separate from the exported game.

For the entrance relief and entrance panels use `node tools/goetheanum_carve.cjs <mesh-directory>`. For chairs and lectern see [Platform research](Platform%20research.md). Use the same Godot packer in both cases.
