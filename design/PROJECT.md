# Project

## Problem
Events are scattered across Luma, Eventbrite and Meetup, it is hard to tell which ones suit you, and walking in alone is awkward.

## Idea
One map of events matched to you, with a way to go with a small group and keep the memory as a photo card.

## Hackathon
- Deen Developers "Build Circuit", Open Build track. Event data partner: Parallel.
- Team of two. Code is written on the day.
- Judges look for a working MVP, a clear pain point and a path to more users.

## Demo highlight
**The map first, then the photo card.**

## Build order
1. Map with event stickers (MapKit annotations) from sample data, pin pop-in
2. Tap a pin: photo card grows from the pin, "Let's see" flips to event details
3. Photo to polaroid card, saved on the device
4. Card appears in albums: year, month, day, card
5. Going solo: finding your group, invite, chat, meeting spot (all staged)
6. Calendar, search and filters, badges, profile, onboarding
7. Dark mode last

## Camera in the Simulator
The iPhone Simulator has no camera. Use `PhotosPicker` for the demo (drag a photo onto the Simulator to add it to the library). On a real iPhone, show the camera when `UIImagePickerController.isSourceTypeAvailable(.camera)` is true and add `NSCameraUsageDescription` to Info.plist.

## Real and staged
| Real | Staged for the demo |
| --- | --- |
| Map, event cards and details | Sign up and log in (Apple, Google, email) |
| Photo cards saved on the device | Matching and other attendees |
| Albums | Group chat |
| Event data, once ingested with Parallel | Meeting zone, locations, check-in, badge progress |

Say clearly in the demo which parts use sample data.

## Event data
Run Parallel **server-side only**. The app reads the stored results (from the database, or a bundled `events.json` as a fallback). Keep each event's source link and do not invent details.

## Suggested models
```swift
struct Event: Identifiable, Codable {
    let id: String
    var title: String
    var startsAt: Date
    var venue: String
    var latitude: Double
    var longitude: Double
    var organiser: String
    var sourceURL: URL?
    var category: String          // Design, Tech, Social, Talks, Art, Music
    var imageName: String?
}
struct Person: Identifiable, Codable { let id: String; var name: String; var interests: [String] }
struct EventGroup: Codable { var eventID: String; var memberIDs: [String]; var accepted: Set<String>; var checkedIn: Set<String>; var zone: String }
struct MemoryCard: Identifiable, Codable { let id: UUID; var eventID: String; var photoFile: String; var note: String; var createdAt: Date }
```
