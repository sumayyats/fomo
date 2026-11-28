# Animations

Recordings come from the design prototype. The Swift files are a starting point that **has not been compiled yet**. Respect Reduce Motion.

## Opening logo (plays once)
<img src="animations/welcome-logo.gif" width="260">

| Step | Motion | Timing |
| --- | --- | --- |
| Logo | pops in from scale 0.4 | 0 to 0.35s |
| Clay ball | drops, m dips on the left, one bounce | lands 0.78s |
| Olive ball | drops, m dips on the right, one bounce | lands 1.62s |
| Balance | m wobbles -7, 4, -2, 0 degrees | until 2.6s |
| Hand over | splash fades, form rises | 2.95 to 3.65s |

Code: `swift/WelcomeAnimation.swift`

## Map pins, photo card, details
<img src="animations/map-pins-card-details.gif" width="260">

| Step | Motion | Timing |
| --- | --- | --- |
| Pins appear | scale 0.3 to 1.1 to 1, staggered | 0.5s, 0.12s apart |
| Pins idle | float up 5pt and back | 3.2s loop |
| Tap pin | card grows from the pin: scale 0.12, -14° to 1.05, +2° to rest | 0.5s, curve (0.2, 0.8, 0.2, 1) |
| Let's see | details flip in: rotate Y -80°, scale 0.9 | 0.45s ease out |

Code: `swift/MapAnimations.swift`

## Albums: years, months, days
<img src="animations/albums-stack.gif" width="260">

Cards stack with 54pt strips showing. Tapping a strip slides that card to the front (0.45s, curve 0.2, 0.8, 0.2, 1). Tapping the front card opens the next level; new cards rise 80pt. The front day card opens the card page.

Code: `swift/AlbumStack.swift`

## Finding your group
<img src="animations/finding-group.gif" width="260">

Rings every 0.8s (2.4s each). Second person at 1.8s, third at 3.6s, then the invite button at 3.9s.

## Meeting spot
<img src="animations/meeting-spot.gif" width="260">

Blue zone pulses every 2s. A friend walks in over 4s.

Code for both: `swift/GroupAnimations.swift`

## Polaroid develops
<img src="animations/photo-develop.gif" width="260">

Card rises 60pt (0.5s), photo goes from washed out to full colour (1.6s).

## Card saved
<img src="animations/card-saved.gif" width="260">

Confetti dots pop in 0.05s apart (0.5s each); the sheet rises.

## Plus menu
<img src="animations/add-menu.gif" width="260">

Tiles spring from the button: 0.45s, curve (0.3, 1.5, 0.5, 1), 0.04s apart.

## Event added
<img src="animations/event-added.gif" width="260">

The new pin lands from above (0.8s after 0.3s) with a repeating ring (1.6s).

Code for the last four: `swift/CardAnimations.swift`
