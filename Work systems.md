# Working together in OAM House

**Edition 06 · A private visit for up to eight people, including the host**

Try this build with people you know and fictional information. The person who hosts keeps the filing room. Other people can join the same visit from Windows or Linux. The house works offline too.

## Start a visit

1. Extract Edition 06 on each computer. Open **OAM House 6.exe** on Windows or **OAM House 6.x86_64** on Linux. Wait until you can walk. Neither player needs the Godot editor.
2. Connect to the same local network or a private VPN that lets the two computers reach each other.
3. The host presses **N**, enters a display name, then chooses **Start hosting**. Check the host address. If there are several adapters, choose **Change network** before anyone joins. Copy the new invitation each time you change networks.
4. Choose **Copy invitation** and send the entire code privately. Your friend presses **N**, enters a name, chooses **Paste**, then **Join**. Press **Resume** to walk around. Use **Y** to wave.
5. As host, open **N → People & permissions**, choose a person, select a role and a department, then choose **Save access**. A change takes effect immediately. If the guest was working at a desk, they may need to open it again.

**Every arrival starts as Visitor.** On the same machine and profile, returning to the same host gives you access to your earlier work. The host gives out roles again each visit. Removing a guest also replaces the invitation. **End visit** disconnects everyone and closes the listener. The host needs to keep the application running while people work together.

### If joining fails

- Copy a fresh invitation after starting a new visit, changing adapters or removing someone. A bare IP address is insufficient. The code also identifies the session and pins its certificate.
- The host listens on one IPv4 interface on TCP port **38431**. An address of `127.0.0.1` reaches only the host computer. Select the LAN or VPN address visible to both players. Check whether the host's connection permits incoming traffic from the other device.
- For friends in different places, the simplest route is a shared private VPN. There is no relay or automatic router configuration. If an administrator has already made the host reachable through a different IPv4 address and TCP port, substitute that address and port in the second part of the invitation. Keep the other parts unchanged.
- Check the edition on both computers and keep the host awake. Only one copy can host on the same address and port at a time.

## Roles and desks

| Role | What it adds |
| --- | --- |
| Visitor | Public spaces, public files and enquiries to a department |
| Member | House files and personal writing |
| Staff | Office and teaching access, presentations, room lighting, shared documents, requests and department reviews |
| Watch | Basement and level 2, rail, operations, broadcasts, public publishing and all records at the Data Centre |
| Director | Ceremonial access, every record at any writing desk and review authority across departments |

The host is a Director. Only the host assigns roles and removes players. An ordinary Watch card does not open the highest ceremonial areas. Departments determine which shared files and reviews follow you. A Staff member assigned to Treasury can review a colleague's spending request from another workstation.

Use **M** to find a room. Aim at a computer or tablet until the prompt appears, then press **E**. The camera moves to that screen. Use the mouse and keyboard there. Press **Esc** to leave. People nearby and the security cameras see the original display while you work. The workstation itself stays in the room.

### Which screen should I use?

The first page follows the equipment and your access. Look for these options when you sit down.

| Place | What opens there |
| --- | --- |
| Reception | One visitor screen starts an enquiry. The other opens the House guide and directions. Staff see incoming questions. |
| Public Affairs | Department papers, slides and publications, with shortcuts for press releases and new presentations |
| Treasury | Requests, amounts and decisions for review, plus a template for a spending note |
| Library and study rooms | A searchable catalogue, reading notes and guides. The course desks also have directions to the member theatre. |
| Meeting tables and teaching desks | Papers and minutes or course slides. **Present** switches to the room display. **Back to desk** returns to your work. |
| Security | Watch and Director users can select camera feeds. In Security control choose a level, select a door operation and confirm it. |
| World table and OIO | Select a pin or city name to move that room’s shared marker. **Start a brief** opens a private draft with the selected city and coordinates. |
| International links and staff training | Change the shared globe channel or training topic. You can also start a link log, print a sample or write the form for a lesson. |
| Staff communications | **Staff files** opens the department papers, **Mail desk** opens incoming requests and **Staff forms** offers dispatch, handover and visitor forms. |
| Keynote foyer and refreshments | Follow a seat route, check the current programme or order a drink at a counter. |
| File archive and Data Centre | Open an aisle in the physical archive, or search the Data Centre register by department, title or reference. |

Lecterns and production consoles have a **Choose file** picker for filed presentations and documents. Even Directors use a writing desk to read mail, create or revise files, process requests and send notices. Public programme screens are read-only.


### Write, file and find

Open **Write**. Give the document a title and type up to 7,200 characters. Drafts save automatically after a pause. **Ctrl+S** saves a draft now. Check the save message before leaving. Use **My work** to pick it up again. A published document needs an explicit revision to update what others see.

If a disconnect or a change of access interrupts your writing, keep the game open. Rejoin the same house with your original role and department, then open a writing desk. **Reopen as a copy** recovers the most recent unsent text as a new draft. Check **My work** for a saved version first. This temporary copy disappears when you close the game.

Choose an audience, then **File document**.

| Audience | Who can read a filed document |
| --- | --- |
| Personal | Its author and the administrative readers described below |
| Department | Staff in the department from any desk, and other staff visiting that department’s designated workstations |
| House | Members, staff and higher roles |
| Public | Everyone in the visit |

Directors can read all records, including drafts. Watch can read all records at the Data Centre. The host stores them on disk. Keep confidential material, account details and real personnel records out of this build.

**Find files** matches a reference, title, text, contributor, department, status, type or UTC date. Access is checked before the host sends results. Use **History** to inspect earlier versions you may read. If someone else files a revision first, reload or save as a copy. Owners and Directors can archive and restore a record. Submitted forms stay locked during review.

At the basement file archive, choose an aisle on **Shelving**. To locate a particular paper, choose **Find files**, open a record and select **Open file bank**. The matching carriage lights up. The hand wheels also work with **E** from the central walkway. The shelves wait for anyone in their path to step clear.

## A two-person example

1. As the visitor, aim at a reception screen and press **E**. Send an enquiry to Membership. The host can open **Inbox**, type a reply and choose **Reply & close**. The answer returns to your inbox.
2. Have the host give you **Staff / Public Affairs**. Open a Public Affairs computer and choose **Write → Spending request**. Enter a purpose, amount and currency. Choose **Submit request**.
3. At a Treasury computer the host or a Treasury reviewer opens **Inbox**. They can approve that revision, ask for changes or decline. A decision records the reviewer, time and revision. No money changes hands.
4. Check **Inbox** for the result. A notification tells online recipients to check a workstation without exposing the subject or amount. A revised submission needs a new decision.

## Present and broadcast

1. At a writing desk, choose **Write → Presentation**. Type three dashes on a line of their own between slides. Long pages split automatically. Choose **House** or **Public**, then **File document**.
2. At the lectern, press **E**. Staff see the speaker controls immediately. Choose **House slides** for a rehearsal, or **Choose file** for a filed presentation. Use **← / →** or **Page Up / Page Down** to preview the pages privately.
3. Choose **Start from slide** and confirm **Show to everyone**. Everyone in the room can see the projected page, including visitors who cannot open the House file. The arrows now change the live slide. **Blank** hides it, **Resume** brings it back and **End show** clears it.
4. Use **Start** to time your talk. The timer is private to that console session. **Pause** and **Reset** leave the room display alone. Lighting changes apply to everyone in the room.

### Keynote Hall

- On **Show**, press **C** for the front curtain or **V** for the rear. Keys **1–5** select lighting scenes. Check the curtain indicators before you start. **Cameras** changes the live relay in the wings and foyer and lets you focus the stage lights.
- Open **Position**. Choose a left, centre or right mark in the back, main or front row of the stage, as seen from the audience. Adjust sideways in **0.5 m** steps with **← / →** or the two buttons. The solid dot follows the stand. The ring follows the shared destination until you pick a mark of your own. **Home** selects its original spot. Choose **Move lectern** to send your selection.
- Step clear after requesting a move from the lectern. The controls close so you can walk away. The stand waits for anyone in its path and raises the front curtain for clearance. Use **Hold** and **Resume** from a wing or the technical balcony to interrupt a move.
- From a wing or balcony screen, choose **Full desk → Stage → Lectern position** for direct moves. The host can save the selected position with a stage setup. Clear the stage before changing scenery. Only the active image from a host's local picture deck is shared.

The member theatre has separate speaker and projection controls. The booth can relay Keynote, show training slides or play a local film. A film plays on the host's computer only.

### Public notices

At a writing desk, **Watch** and **Director** users can select **Broadcast**. Confirm a normal notice to post it to public TVs for five minutes. An emergency interrupts presentations, posts a banner to all connected players and stays until cleared. Choose **Clear screens** to resume the previous slide. This is an in-game feature.

## Where the records live

The host's application folder contains `House records` and a separate `visit.cfg` device profile.

- Windows usually uses `%APPDATA%\Godot\app_userdata\OAM House\`.
- Linux normally uses `~/.local/share/godot/app_userdata/OAM House/` or the corresponding path under `XDG_DATA_HOME`.

The host keeps up to 3,000 records with up to 16 earlier revisions each. **Current** holds the latest verified file. **Previous** preserves the preceding version. **Daily** refreshes on a write when the snapshot is at least 24 hours old. On startup the host tries the previous and daily copies if the current one cannot be read.

These are local recovery copies. For a separate backup, end the visit, close the house and copy the host's application folder to protected storage. To restore, keep a copy of the existing folder first and restore the saved records with the matching host profile. Keep the profile private. Guests should also keep their own device profile to retain authorship. Never include these folders in the game package or a source repository.

## Scope of this edition

The app uses a direct encrypted connection with a session-specific invite. The host checks roles, document access and the reported player position for workstation operations. Position comes from the visiting client, and a device profile is not a verified organisational identity. Saved JSON is readable by whoever controls the host computer. This is a trial for trusted participants.

The release has no cloud synchronisation, external document store, permanent staff directory, voice chat or payment system. For operational deployment, the next step would be verified accounts and a separately backed-up records service with access controls independent of the 3D client. Approved handbook material could later be imported from a separate content repository. Live records stay out of GitHub.
