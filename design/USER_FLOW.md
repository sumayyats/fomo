# User flow

```mermaid
flowchart TD
  W[Create account] --> O1[About you] --> O2[Interests] --> O3[How you go] --> O4[Ready] --> MAP
  MAP[Map] -->|tap sticker| PC[Photo card]
  PC -->|Let's see| D[Event details]
  D -->|I'm going| CAL[Calendar]
  D -->|Going solo| F[Finding your group]
  F --> N[Notification: invite]
  N -->|all 3 accept| CH[Group chat]
  CH -->|Map| MS[Meeting spot]
  MS -->|I'm here| B[Walk-in badge]
  MAP --> CAM[Camera] --> CAP[Polaroid card] --> SAV[Card saved] --> CARD[Card] --> SH[Share]
  MAP -->|plus button| MENU[Trophies, Community, Add event]
  MENU --> B
  B --> AL[Cards: years, months, days] --> CARD
```

## Navigation
This is the latest navigation. Use it even where older notes list a Trophies tab.

- **Bottom bar:** Map, Calendar, Camera, Profile in one frosted pill
- **Round + button:** opens vertical tiles for Trophies (Badges and Cards), Community, Add event
- **Top:** the fomo logo on the map screens, Create account, Log in, Camera and New card; other screens show the page name (some, like Card saved, have neither). Notifications and chat sit on the right on the main tabs; map screens also have a search button to the left of them (opens Search).

## Going solo rules
- You are matched with 2 others (group of 3) by shared interests.
- Each person accepts or declines. Declining means going alone.
- Chat and the meeting zone open once all 3 accept.
- Checking in with your group unlocks the walk-in badge.
