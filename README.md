# OAM House  ·  Edition 02

A walkable digital headquarters for the Organization for the Anthropocentrical Movement and The Watch. The exterior court, reception, two-storey atrium, public wings, private suites, basement railway and sculpture gardens share one continuous Godot world.

**[Run the Windows edition](Windows/OAM%20House%202.exe)** or open [project.godot](project.godot) in Godot 4.7.2 and press **F5**. The script in [house.gd](house.gd) constructs the world at runtime. The scene tree will look sparse in the editor before you play. The Windows application has its resources embedded. The source archive includes the project and compact photo previews. The playable EXE and full-size renders are separate.

[Browse 80 views](Current%20views/index.html)  ·  [Room construction and display API](tools/API.md)  ·  [Ceremonial design](Ceremonial%20design.md)

The full Windows folder includes a [silent walkthrough](Windows/OAM%20House%202%20walkthrough.mp4) captured directly in Godot. In the gallery, choose **Watch film** and select a room to jump to its chapter. The source ZIP includes the camera paths and [render instructions](tools/API.md#walkthrough-film). The film is distributed separately from the ZIP.

## First visit

1. Walk between the pools, through the automatic glass doors and into the circular security portal. Keep going until the doors behind you close. Wait for green, then continue to the reception desk.
2. Go around either end of the desk. The main glass doors open into the atrium. The two stairs at the far end lead to the gallery. The bookshop opens off the west side.
3. Press **M**. Pick a floor and then a room by name or on the plan. For a department, choose its entrance or an individual office. The blue light travels along the floor inlays. A bearing beside the room name helps when the inlay is behind you. The guide resumes after each lift or train journey.
4. For your private rooms, pick **2 → Principal’s office → Private office**. At the lift, press **E** to call it if necessary. Step inside, press **E** and then **2**. Present your Watch card at the office door. There is a second, independently lockable door beyond the waiting room. Facing the principal’s desk, the residence is to the left and the World Table is to the right.
5. For the gardens, select **B → Sculpture gardens**. The route takes you to the nearest station. Follow the driving instructions below. The fourth platform opens onto the garden stair.

## Controls

| Key | Action |
| --- | --- |
| Mouse, W A S D | Look and walk |
| Shift, Space | Sprint and jump |
| E or left click | Use the nearby door, reader, lift, archive wheel, chair, train or plant controls |
| L | Lock or unlock a nearby private door |
| M or Tab | Floor plan, destination and route controls |
| P | Lighting, clock, climate, card, motion, sound and rendering options |
| B, G, 1, 2 | Pick a level while the lift panel is open |
| H | Toggle the interface for a clean view |
| F11 | Toggle full screen |
| Esc | Close a panel or open the visitor guide and quit menu |

Start with a **Watch** card so that every space can be visited. Switch to **Guest** in the device on a public floor to try the restricted doors. The basement and level 2 require a Watch card, as do the internal training and office rooms. The card simulates access for a single visitor. All settings, door states and display feeds last for the current session.

**Doors and seating.** Glass doors open on approach. Follow the prompt at manual doors and card readers. Use **L** for privacy. If you are standing in a doorway, step clear for it to close. Look at a seat and press **E** to sit down. Press **E** or move to stand. A short wait in either reception salon calls you forward to the service rooms.

**Garden Line.** From west to east the stops are **West wing → Assembly → East wing → Gardens**. Use **E** at the platform to call the train. Board through the centre doors and walk to the driving desk at the end indicated by your route. Press **E** to take control. Hold **W** to apply power and **S** to brake. Releasing power lets the train coast. Station protection slows the train at the next platform. You can hand the current leg over to automatic drive with **E** once moving and walk or sit in the carriage. To continue beyond a station, take the desk again. Use the westbound desk to return from the gardens.

**House controls.** The device adjusts either the current area or the whole house. The roof louvers move with the lighting. Pause the clock or change the hour to see the day and night lighting. The plant room has a physical temperature indicator. In the file archive use **E** at the mobile shelving from the centre aisle. Clear a closing aisle before moving a bank. Performance mode reduces reflections and render resolution for slower hardware.

## The four levels

| Level | Spaces |
| --- | --- |
| G · Public concourse | Arrival court, security, reception, atrium, bookshop, two waiting salons with consultation rooms, library, reading room, public classroom, press briefing, ceremonial hall and 612-seat keynote auditorium |
| 1 · Gallery and training | Upper gallery, two seminar rooms, staff briefing, two meeting rooms, offices I and II, Public Affairs reception, marketing, public relations, media studio, production and director |
| 2 · The Watch | Principal’s suite, residence, World Table, boardroom, council, private temple, treasury, members’ lounge, tea bar, reading club, restaurant, kitchen and private dining |
| B · Undercroft | Ten-seat circular assembly, data centre, plant and power, file archive, reserve storage, three indoor stations and the line to the gardens |

## Future information system

The house starts offline. All data shown on the screens is illustrative. There is no account, external service or personal knowledge base connected. The 164 registered display surfaces include the curved keynote screen, the World Table and both wall charts. A separate adapter can publish a Godot texture or live viewport to any individual surface. See [the integration guide](tools/API.md).

## Design and credits

The interiors draw on the supplied photographs and the [Flag Building tour](https://www.scientology.org/churches/flag-land-base/scientology-the-new-flag-building.html). Champagne metal marks the public reception and principal arrival axis. Brushed silver carries through the working areas, with smoked stone and darker metal on The Watch level. The ceremonial spaces adapt the documented room arrangement described in [the research notes](Ceremonial%20design.md).

The OAM mark was supplied by the project owner. Its relief mesh was generated from that SVG. The stone floor uses [Marble 01 by Poly Haven](https://polyhaven.com/a/marble_01) under CC0. The maps use [public-domain Natural Earth data](https://www.naturalearthdata.com/about/terms-of-use/). The architectural meshes, display layouts, interior finishes, foliage, motion and synthesized sound effects are project assets. [Godot and third-party notices](Windows/Notices.txt) accompany the Windows build.
