# Screens

Images show each screen at rest. "Goes to" lists every screen it links to. Toggles and chips also respond within the screen.

## Onboarding

### Create account (`Welcome`)
First screen on opening: logo animation (`swift/WelcomeAnimation.swift`), then this form over a faint map.
Goes to: `OnboardAbout`, `Login`

<img src="screens/light/Welcome.png" width="240"> <img src="screens/dark/Welcome.png" width="240">

### Log in (`Login`)
Goes to: `NavB` (map), `Welcome` (sign up)

<img src="screens/light/Login.png" width="240"> <img src="screens/dark/Login.png" width="240">

### About you (`OnboardAbout`)
The user types their own name. No LinkedIn autofill.
Goes to: `Welcome`, `OnboardInterests`

<img src="screens/light/OnboardAbout.png" width="240"> <img src="screens/dark/OnboardAbout.png" width="240">

### Interests (`OnboardInterests`)
Goes to: `OnboardAbout`, `OnboardStyle`

<img src="screens/light/OnboardInterests.png" width="240"> <img src="screens/dark/OnboardInterests.png" width="240">

### How you go (`OnboardStyle`)
Goes to: `OnboardInterests`, `OnboardReady`

<img src="screens/light/OnboardStyle.png" width="240"> <img src="screens/dark/OnboardStyle.png" width="240">

### Ready (`OnboardReady`)
Goes to: `OnboardStyle`, `NavB`

<img src="screens/light/OnboardReady.png" width="240"> <img src="screens/dark/OnboardReady.png" width="240">

## Map and events

### Map (home) (`NavB`)
Goes to: `Search`, `Notifications`, `Chats`, `Finding`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/NavB.png" width="240"> <img src="screens/dark/NavB.png" width="240">

### Photo card from a pin (`Preview`)
Goes to: `Search`, `Notifications`, `Chats`, `Finding`, `Calendar`, `NavB`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Preview.png" width="240"> <img src="screens/dark/Preview.png" width="240">

### Event details (`Details`)
Goes to: `Search`, `Notifications`, `Chats`, `Finding`, `Calendar`, `NavB`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Details.png" width="240"> <img src="screens/dark/Details.png" width="240">

### Plus menu (`NavBOpen`)
Goes to: `Search`, `NavB`, `Notifications`, `Chats`, `Badges`, `Community`, `AddEvent`, `Calendar`, `Camera`, `Profile`

<img src="screens/light/NavBOpen.png" width="240"> <img src="screens/dark/NavBOpen.png" width="240">

### Search (`Search`)
Goes to: `NavB`, `Filters`, `Details`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Search.png" width="240"> <img src="screens/dark/Search.png" width="240">

### Filters (`Filters`)
Goes to: `Search`

<img src="screens/light/Filters.png" width="240"> <img src="screens/dark/Filters.png" width="240">

### Add event (`AddEvent`)
Goes to: `NavB`, `EventAdded`

<img src="screens/light/AddEvent.png" width="240"> <img src="screens/dark/AddEvent.png" width="240">

### Event added (`EventAdded`)
Goes to: `Search`, `Preview`, `Details`, `Share`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/EventAdded.png" width="240"> <img src="screens/dark/EventAdded.png" width="240">

## Going solo

### Finding your group (`Finding`)
Goes to: `Details`, `Notifications`, `NavB`

<img src="screens/light/Finding.png" width="240"> <img src="screens/dark/Finding.png" width="240">

### Notifications (`Notifications`)
Goes to: `ChatThread`, `Followers`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Notifications.png" width="240"> <img src="screens/dark/Notifications.png" width="240">

### Chats (`Chats`)
Goes to: `ChatThread`, `Notifications`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Chats.png" width="240"> <img src="screens/dark/Chats.png" width="240">

### Group chat (`ChatThread`)
Goes to: `Chats`, `MeetSpot`, `Badges`

<img src="screens/light/ChatThread.png" width="240"> <img src="screens/dark/ChatThread.png" width="240">

### Meeting spot (`MeetSpot`)
Goes to: `ChatThread`, `Badges`

<img src="screens/light/MeetSpot.png" width="240"> <img src="screens/dark/MeetSpot.png" width="240">

## Camera and cards

### Camera (`Camera`)
Goes to: `NavB`, `Capture`, `Cards`

<img src="screens/light/Camera.png" width="240"> <img src="screens/dark/Camera.png" width="240">

### Polaroid card (`Capture`)
Goes to: `Camera`, `Saved`

<img src="screens/light/Capture.png" width="240"> <img src="screens/dark/Capture.png" width="240">

### Card saved (`Saved`)
Goes to: `NavB`, `Card`, `Share`

<img src="screens/light/Saved.png" width="240"> <img src="screens/dark/Saved.png" width="240">

### Card (`Card`)
Goes to: `Cards`, `Share`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Card.png" width="240"> <img src="screens/dark/Card.png" width="240">

### Share (`Share`)
Goes to: `Cards`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`, `Card`

<img src="screens/light/Share.png" width="240"> <img src="screens/dark/Share.png" width="240">

## Trophies and albums

### Badges (`Badges`)
Goes to: `Cards`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Badges.png" width="240"> <img src="screens/dark/Badges.png" width="240">

### Albums (`Cards`)
Goes to: `Badges`, `Card`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Cards.png" width="240"> <img src="screens/dark/Cards.png" width="240">

### Day stack (`Month`)
Goes to: `Badges`, `Cards`, `Card`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Month.png" width="240"> <img src="screens/dark/Month.png" width="240">

## Calendar

### Calendar (`Calendar`)
Goes to: `CalendarMonth`, `Details`, `ChatThread`, `Finding`, `Card`, `Notifications`, `Chats`, `NavB`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Calendar.png" width="240"> <img src="screens/dark/Calendar.png" width="240">

### Calendar month (`CalendarMonth`)
Goes to: `Calendar`, `Details`, `ChatThread`, `Notifications`, `Chats`, `NavB`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/CalendarMonth.png" width="240"> <img src="screens/dark/CalendarMonth.png" width="240">

## Community

### Community (`Community`)
Goes to: `Following`, `Followers`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Community.png" width="240"> <img src="screens/dark/Community.png" width="240">

### Following (`Following`)
Goes to: `Community`, `Followers`, `ChatThread`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Following.png" width="240"> <img src="screens/dark/Following.png" width="240">

### Followers (`Followers`)
Goes to: `Community`, `Following`, `ChatThread`, `Notifications`, `Chats`, `NavB`, `Calendar`, `Camera`, `Profile`, `NavBOpen`

<img src="screens/light/Followers.png" width="240"> <img src="screens/dark/Followers.png" width="240">

## Profile

### Profile (`Profile`)
Goes to: `Settings`, `OnboardAbout`, `Share`, `Calendar`, `Notifications`, `Chats`, `NavB`, `Camera`, `NavBOpen`

<img src="screens/light/Profile.png" width="240"> <img src="screens/dark/Profile.png" width="240">

### Settings (`Settings`)
Goes to: `Profile`, `Welcome`

<img src="screens/light/Settings.png" width="240"> <img src="screens/dark/Settings.png" width="240">
