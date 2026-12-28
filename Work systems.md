# Working together in OAM House

**Edition 05 · A private visit for up to eight people, including the host**

Try this build with people you know and fictional information. The person who hosts keeps the filing room. Other people can join the same visit from Windows or Linux. The house works offline too.

## Start a visit

1. Use Edition 05 on both computers. Extract the whole package. Start the Windows executable or run `"./OAM House 5.x86_64"` from the Linux folder.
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
| Director | Ceremonial access, every record at any workstation and review authority across departments |

The host is a Director. Only the host assigns roles and removes players. An ordinary Watch card does not open the highest ceremonial areas. Departments determine which shared files and reviews follow you. A Staff member assigned to Treasury can review a colleague's spending request from another workstation.

Use **M** to find a room. Aim at a computer or tablet until the prompt appears, then press **E**. The camera moves to that screen. Use the mouse and keyboard there. Press **Esc** to leave. People nearby and the security cameras see the original display while you work. The workstation itself stays in the room.

### Write, file and find

Open **Write**. Give the document a title and type up to 7,200 characters. Drafts save automatically after a pause. **Ctrl+S** saves a draft now. Check the save message before leaving. Use **My work** to pick it up again. A published document needs an explicit revision to update what others see.

Choose an audience, then **File document**.

| Audience | Who can read a filed document |
| --- | --- |
| Personal | Its author and the administrative readers described below |
| Department | Staff in the department from any desk, and other staff visiting that department’s designated workstations |
| House | Members, staff and higher roles |
| Public | Everyone in the visit |

Directors can read all records, including drafts. Watch can read all records at the Data Centre. The host stores them on disk. Keep confidential material, account details and real personnel records out of this build.

**Find files** matches a reference, title, text, contributor, department, status, type or UTC date. Access is checked before the host sends results. Use **History** to inspect earlier versions you may read. If someone else files a revision first, reload or save as a copy. Owners and Directors can archive and restore a record. Submitted forms stay locked during review.

At the basement file archive a Watch user can open a record and choose **Open file bank**. The matching carriage lights up. **Equipment** also lets you pick an aisle. The hand wheels work with **E** from the central walkway. The shelves wait for anyone in their path to step clear.

## A two-person example

1. As the visitor, aim at a reception screen and press **E**. Send an enquiry to Membership. The host can open **Inbox**, type a reply and choose **Reply & close**. The answer returns to your inbox.
2. Have the host give you **Staff / Public Affairs**. Open a Public Affairs computer and choose **Write → Spending request**. Enter a purpose, amount and currency. Choose **Submit request**.
3. At a Treasury computer the host or a Treasury reviewer opens **Inbox**. They can approve that revision, ask for changes or decline. A decision records the reviewer, time and revision. No money changes hands.
4. Check **Inbox** for the result. A notification tells online recipients to check a workstation without exposing the subject or amount. A revised submission needs a new decision.

## Present and broadcast

From **Write → Presentation**, put three dashes on a line of their own between slides. Long pages are divided automatically. Choose **House** or **Public**, then **File document**. Only appropriate filed material appears in the presentation picker.

At the lectern use **E → Room controls → Choose file**. Pick the document, choose **Present here** and confirm **Show to everyone**. Visitors in the room can see the slide, including people who cannot open the underlying House file. Use the left and right arrows for slides. **Blank** pauses the picture. **End show** restores the usual display. **House slides** starts a practice presentation.

Room controls reflect the installed equipment. In Keynote Hall use **C** for the front curtain, **V** for the rear, **1–5** for lighting scenes, and **Equipment** for focus and the stage relay. Move off the stage before changing the scenery from the technical desk. For a local image deck use the host's theatre controls. Only the active slide image is sent. A local film in the member cinema plays on the host computer only.

**Watch and Director** users can select **Broadcast**. Confirm a normal notice to post it to public TVs for five minutes. An emergency interrupts presentations, posts a banner to all connected players and stays until cleared. Choose **Clear screens** to resume the previous slide. This is an in-game feature.

## Where the records live

The host's application folder contains `House records` and a separate `visit.cfg` device profile.

- Windows usually uses `%APPDATA%\Godot\app_userdata\OAM House\`.
- Linux normally uses `~/.local/share/godot/app_userdata/OAM House/` or the corresponding path under `XDG_DATA_HOME`.

The host keeps up to 3,000 records with up to 16 earlier revisions each. **Current** holds the latest verified file. **Previous** preserves the preceding version. **Daily** refreshes on a write when the snapshot is at least 24 hours old. On startup the host tries the previous and daily copies if the current one cannot be read.

These are local recovery copies. For a separate backup, end the visit, close the house and copy the host's application folder to protected storage. To restore, keep a copy of the existing folder first and restore the saved records with the matching host profile. Keep the profile private. Guests should also keep their own device profile to retain authorship. Never include these folders in the game package or a source repository.

## Scope of this edition

The app uses a direct encrypted connection with a session-specific invite. The host checks roles, document access and the reported player position for workstation operations. Position comes from the visiting client, and a device profile is not a verified organisational identity. Saved JSON is readable by whoever controls the host computer. This is a trial for trusted participants.

The release has no cloud synchronisation, external document store, permanent staff directory, voice chat or payment system. For operational deployment, the next step would be verified accounts and a separately backed-up records service with access controls independent of the 3D client. Approved handbook material could later be imported from a separate content repository. Live records stay out of GitHub.
