# FOMO design handoff (for Codex and Xcode)

FOMO is a London event map that helps you not walk in alone. We are building it in **SwiftUI**, tested in the **iPhone Simulator**.

## Read in this order
1. [PROJECT.md](PROJECT.md): problem, scope, what is real and what is staged
2. [USER_FLOW.md](USER_FLOW.md): the journey and navigation
3. [SCREENS.md](SCREENS.md): every screen, light and dark, with where each tap goes
4. [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md): colours, type, shapes, logo
5. [ANIMATIONS.md](ANIMATIONS.md): recordings, timings and SwiftUI code

## Prompt to paste into Codex

```
Read design/START_HERE.md and every file it links to, including the screen images.
Then inspect the code that already exists in this project. Do not rebuild or replace what works.
Tell me in a short list what is already done, what differs from the designs, and your plan.
Build in the order in design/PROJECT.md. After each step, tell me how to test it in the iPhone Simulator.
Use the SwiftUI files in design/swift as a starting point for animations and colours. They have not been compiled yet, so fix any errors.
Never put API keys or secrets in the app or the repository.
```

If your local project is not on this branch, run this inside it to copy only the design folder:

```
git fetch origin Design-Swift-UI
git checkout origin/Design-Swift-UI -- design
```

## Notes
- The designs use a 390 x 844 point canvas. Use safe areas and flexible layout, not fixed positions.
- Demo images are in `design/images/` (event photos, faces, organiser logos, entrance, sample photo card). Add them to the Xcode asset catalog. Sara and Priya are initials on purpose. Any remaining dashed box is still a placeholder.
- Sign in: use Apple's and Google's official button assets in the app (`images/apple.png` and `google.png` are mockup crops only). No Facebook. For the demo the buttons just continue, with no real authentication.
- `design/sample-events.json` holds the invented demo events; its image names match `design/images/`.
- `prototype/` holds the HTML source of the screens, for exact values only. It is not app code and does not run on its own.
- All events, people and numbers in the designs are sample data.
