# Working in OAM House

**Design proposal for the next phase.** The current house still uses illustrative records. Nothing in this proposal connects to real accounts or uploads visitor data.

## One task to build first

A marketing volunteer needs approval for a leaflet. At a Public Affairs desk they choose **New → Spending request**, enter the purpose, amount and currency, and attach a quote. The draft saves automatically. They see who will review it before pressing **Submit**.

The finance director can open the same request at their desk or in a browser. They can approve that exact revision, ask for a change, or decline with a reason. If they are away, it waits in the Treasury inbox. A designated deputy can pick it up. The volunteer can check progress without joining a session. Approval records a decision and never moves money.

The archive keeps the request, quote, revisions and signed-in decision together under one reference. A person with access can find it by reference, contributor, department, date or text. A revision after approval needs a new decision.

## What the visitor sees

Give every terminal the same four tabs, **Inbox**, **Write**, **Find** and **My work**. Each desk opens the most useful one for its location. Keep a shortcut to the same work on the device. Walking to a particular office should be a way to meet someone, never a prerequisite for finishing a task.

| Place | How it would work |
| --- | --- |
| Reception | Open a blank enquiry form. Show the sender a reference, route it to the right desk and clear the form between visitors. |
| Office | Open a short editor with title, text, lists, links, attachments, undo and visible save status. Reuse templates for routine work. |
| Treasury | Triage requests by age, responsible person, currency and status. Keep the amount and current revision beside the decision buttons. |
| Filing cabinet | Each drawer opens one saved search. Moving the archive stacks identifies the correct aisle. The same reference works everywhere. |
| Meeting room | Preview a specific page, confirm who can see it, then put an approved copy on a screen. Stop sharing or let the presentation expire. |
| Public TV | Show a published notice, timetable or event slide. Show the house mark when a publication expires. Keep personal dashboards off public walls. |

Show the original language, the viewer’s local time and an explicit time zone for scheduled events. Let volunteers work from a low-bandwidth browser using the same records as the 3D client. Keep optional availability separate from the work queue. No proximity chat is needed.

## How to keep it simple

Use one small application service for the browser and Godot, a managed relational database for records, and separate storage for attachments. A document has one identifier. Revisions, decisions and files point to it. Each editor sends its last saved revision with changes. If two people edited the same draft, preserve both versions and show the differences before merging. On connection loss keep the draft clearly marked **Unsynced**. Wait for server confirmation before marking a decision complete.

Use the house’s [display registry](tools/API.md) to identify screens. Give a screen a channel and send it only the selected publication. A workstation opens a private overlay visible only to its user. Bind accounts to roles and departments on the service. Check access on every read, edit, search and publication. A Watch card, avatar, room location or multiplayer host conveys no authority over real records. Close private overlays when the user leaves the desk, locks the device or times out.

## Multiplayer and backup

Start with two visitors in separate clients. Synchronise movement, the seven silhouettes, appearance choices, gestures and seated poses. Give one host authority over the doors, lift, train and seat occupancy. Reconnect to the current state. Keep personnel files, passwords, drafts and decisions out of the shared world state. A private tabletop screen should stay blank to a bystander.

Keep the game source in its existing GitHub repository. If the team wants reviewed handbook pages or templates, use a separate private content repository and import only approved revisions. Keep live requests, membership and attachments in the work service. Plan automatic daily backups of the database and matching file versions to a separate account. Verify restoration with a sample request, quote, permissions and decision history before real work starts. Test restores regularly and agree retention and recovery targets with the organisation.

**First trial.** Use fictional data and two roles. Submit a request, disconnect the author, return it for changes, edit from a browser, approve, retrieve it from a cabinet and restore the record from backup. Verify that an unrelated visitor can neither find the request nor see it on a room screen.
