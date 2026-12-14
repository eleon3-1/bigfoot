# BigFoot – Hiking & Outdoor Adventure Tracker

BigFoot is a Flutter + Firebase app for hikers. Hikers can find trails, record a hike, save it to their account, share it with the community, earn trophies, save trail packs, and get AI trail rankings.

**Team:** Eduardo Leon, Cuong Mai
**Track:** Undergraduate

## Who did what

| Eduardo Leon | Cuong Mai |
|---|---|
| Sign In, registration, password reset | Record Hike (timer, pause/resume, SOS) |
| Profile & Safety | Hike Completed (save + share) |
| Home dashboard | Community Feed (posts, reviews, report) |
| Discover Trails + filters | Trophies (badges from saved hikes) |
| Trail Detail + map preview | Offline Maps (trail packs per user) |
| Interrupted hike recovery | AI Trail Ranking (Firebase AI Logic) |

## Features

- Sign in, create an account, reset your password
- Profile with emergency contact and privacy settings
- Search and filter trails by distance, difficulty and terrain
- Record a hike with pause and resume
- Save hikes to Firestore and see them on Home
- Share hikes and reviews to the Community Feed
- 9 trophies calculated from your saved hikes
- Download trail packs to your account
- AI trail ranking with a safe fallback

## Tech stack

- **Flutter (Dart)**
- **Firebase Authentication:** sign in, user ID
- **Cloud Firestore:** hikes, packs, posts, profiles
- **Firebase AI Logic (Gemini Developer API):** trail ranking
- **flutter_map + OpenStreetMap:** trail map preview

## How to run

1. Install Flutter and clone this repo
2. Run `flutter pub get`
3. flutter pub add flutter_map:8.4.0 latlong2:0.9.1 url_launcher:6.3.3
4. flutter pub add firebase_ai
5. Start an Android emulator
6. Run `flutter run`


Firebase is already set up in `lib/firebase_options.dart` (project `bigfoot-d509d`).

## Firebase setup

- **Authentication:** Email/Password turned on
- **Firestore:** database `(default)`
- **AI Logic:** Gemini Developer API turned on
- **App Check:** enforcement is turned off for AI Logic during development

## Firestore structure

| Collection | Fields |
|---|---|
| users/{uid} | fullName, contactName, contactPhone, isPublic, shareLocation, photo |
| users/{uid}/hikes/{hikeId} | trailName, miles, seconds, note, completedAt, shared |
| users/{uid}/packs/{trailName} | name, park, mb, downloadedAt |
| posts/{postId} | title, info, note, type, reportCount, createdAt |

## Security rules

- Users can only read and write their own profile, hikes and packs
- Signed-in users can read and create posts
- Posts can only be updated to raise `reportCount` by 1
- Posts can't be deleted

## Featured AI Logic: Trail Ranking

- **Input:** hiker level, preferred distance, and trail info (miles, difficulty, terrain, permit, data age)
- **Output:** ranked trails with a confidence score and reason, plus rejected trails with a reason
- **Baseline:** distance-only ranking with no safety checks
- **Metric:** unsafe trails in the top 3
- **Results:** distance-only had 1 unsafe trail in both test scenarios, and the AI had 0
- **Fallback:** if the data is over 180 days old, or Gemini fails or times out, the app uses a safe distance ranking
- **Safety check:** the app removes any unsafe trail Gemini ranks
- **Privacy:** only trail data, level and distance are sent to Gemini. No name, email or location

To test it: Me → AI Trail Ranking → pick a scenario → Rank trails.

## Testing

- **Normal:** a saved hike shows up in Recent Hikes and in Firestore
- **Boundary:** tapping Save twice saves one hike, a trail can't be downloaded twice, and downloads are limited to 500 MB
- **Failure:** without a Firestore rule for hikes, Home can't load the history. AI failure triggers the fallback

## Known limitations

- Distance is simulated, not real GPS
- Battery, location permission and noisy GPS are not handled yet
- SOS doesn't send a real message
- Add a Photo isn't built yet
- Private profiles still show in the Feed
- AI confidence scores aren't well calibrated
- No automated tests

## Next steps

- Real GPS tracking with permission and battery checks
- Sync offline hikes to Firebase when the connection comes back
- Register App Check and turn enforcement back on