# FOMO

FOMO helps people discover events in London and find someone to walk in with. The idea came from a familiar moment: you’ve found a talk you’d love to attend, but walking through the door alone feels daunting. FOMO brings event discovery, small-group meetups and photo memories into one iPhone experience.

Built for the Deen Developers Hackathon. Open [ios/FOMO.xcodeproj](ios/FOMO.xcodeproj) in Xcode, choose the FOMO scheme and run on an iPhone simulator or a connected iPhone. Camera capture requires a real iPhone. The simulator supports choosing a photo from the library.

[Live web demo](https://fomoevent.netlify.app/) · [Web app source](https://github.com/sumayyats/fomo/tree/web-app) · [Design handoff](design/START_HERE.md)

## The experience

| Destination | What happens there |
| --- | --- |
| Map | Explore London through event stickers. Tap a sticker to open the event, search by interest or neighbourhood, or add your own event. |
| Calendar | Switch between week and month views to see upcoming plans and past events. |
| Camera | Take or choose a photo, pick the event and add a note to make a Polaroid-style memory card. |
| + → Trophies | Browse achievement badges or open Cards to revisit memories by year, month and day. |
| Profile | Manage interests and appearance preferences. |

### Going solo

The demo flow starts on the event page. Tap **Going solo** to match with two other attendees. When all three accept, the group chat and meeting zone open so everyone knows where to meet. Attendees can also decline and go independently. Group check-ins, distinct events attended and new connections contribute to trophies. One planned monthly milestone is attending three different events in a month.

### What works in the prototype

The iPhone simulator build includes tappable map stickers, calendar views, search and filters, an add-event form, photo selection, card creation and memory albums. Created events and cards stay on the device. The badge gallery uses sample progress. The demo stages matching, group chat and check-in. The native map loads the published London event feed and falls back to bundled listings.

A separate web demo uses Parallel server-side to discover upcoming London events. The next engineering milestone is one repeatable ingestion run:

1. Research upcoming in-person events across selected categories and extract structured JSON.
2. Check the event date, original listing URL and London location. Mark postcode-based coordinates as approximate.
3. Save verified records to Supabase using a stable identifier so repeat runs avoid duplicates.
4. Read the stored events onto the map with a link back to each original listing.

The milestone is complete when a verified event appears as a map pin and a second run updates the same record.

## Design and contributions

FOMO uses Urbanist headings, DM Sans body text and a plum, sage, clay and powder-blue palette. The map sticker expands into an event card, and the camera flow turns a photo into a keepsake. Both interactions are being refined in Figma.

Contributors can open an issue with the screen, expected interaction and relevant Figma frame, or submit a pull request focused on one flow.
