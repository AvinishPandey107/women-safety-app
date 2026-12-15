# Women Safety App User Manual

## What this build currently provides

- Child and parent account registration/login using Firebase Authentication and a `users/{uid}` Firestore profile.
- A child navigation bar with Home, Contacts, Chats, Profile, and Reviews pages.
- Home emergency-call shortcuts for 112, 102, 101, and 100. These initiate real calls; do not tap them for a classroom test.
- Nearby Police Station, Bus Stop, Hospital, and Pharmacy searches centered on a GPS position. Android first tries a `geo:` link and then falls back to Google Maps on the web.
- A device-contacts listing after Android contacts permission is granted.
- A parent role screen.

The Chats, Profile, Reviews, Parent, and Live Location panels are currently placeholders or incomplete. This build does not send an SOS message to a guardian, provide a live Guardian Dashboard, or store safety reviews. It does not provide Walk With Me, geofencing, BLE relay, fake calls, sensor triggers, or audio evidence. The 4-digit PINs, countdown, and Safe Test Mode described in the original proposal are not implemented and must not be presented as working features.

## Hardware and privacy

- **GPS/location:** Used only when a nearby-place card is tapped. The app requests foreground location permission and may use a previously cached position if a fresh fix times out. A cached location can be stale; confirm the timestamp/location in Maps before relying on it.
- **Cellular/phone:** Emergency cards place real calls. Calling availability depends on the device, SIM, carrier, and Android permissions.
- **Contacts:** The Contacts page requests access to list phone contacts.
- **Microphone, Bluetooth, accelerometer/gyroscope, camera/flashlight, and background location:** Not used by this build.
- There is no hidden recording, covert background route tracking, siren, or flashlight behavior.

## First use

1. Install the app on Android and connect to the internet for Firebase account operations.
2. Register as a Child or Parent with a valid email address, phone number, and password. Registration also asks for the other role's email, but this build does not link the accounts into a guardian relationship.
3. Sign in with the created account. The selected role is saved locally for app routing.
4. On the Child Home screen, grant foreground location permission when prompted if you want to use nearby-place searches. Enable Android Location if it is off.
5. On the Contacts page, grant contacts permission if you want to view the device's contacts. Contacts are not saved as trusted responders by this build.

## Nearby-place searches

1. Open **Home** and scroll to **Explore LiveSafe**.
2. Tap Police Station, Bus Stop, Hospital, or Pharmacy.
3. Allow location access if Android asks. The app obtains a high-accuracy fix with a 12-second timeout, then tries the operating system's last-known location and its local coordinate cache.
4. Google Maps opens with the selected search centered on the acquired coordinates. If location is off or permission is denied, use **Open settings**, enable the relevant setting, and retry.
5. If the app says it is using the last available location, verify it in Maps before using the result.

## Emergency calling

The emergency cards place calls directly to the numbers shown in the app: 112 (Active Emergency), 102 (Ambulance), 101 (Fire Brigade), and 100 (Police). They are not a silent SOS workflow and do not send a location or notify a saved contact. Use them only for a genuine emergency. Never test-call emergency services during a demonstration.

## Five-minute, two-phone college demonstration

Prepare both phones on Wi-Fi, install the same build, and sign in beforehand with separate Child and Parent accounts. Keep the phones in a safe, non-emergency setting.

| Time | Phone A (Child) | Phone B (Parent/evaluator) |
|---|---|---|
| 0:00-0:45 | Sign in and show the Child navigation tabs and Home screen. | Sign in with the Parent account and verify role-based routing. The current Parent screen is a placeholder. |
| 0:45-1:45 | Open Contacts and show the Android contacts permission/list if comfortable sharing it. Do not select or transmit contact data. | Observe that contacts are displayed locally; there is no trusted-contact sync in this build. |
| 1:45-3:30 | Tap Police Station and Hospital, grant foreground location permission, and show the Google Maps results. | Compare the centered location with Phone B's own Maps location. If the cached-location notice appears, point out that it may be stale. |
| 3:30-4:15 | Return Home and point out the emergency call shortcuts without tapping them. | Confirm no call, message, recording, or hidden tracking was triggered by the nearby search. |
| 4:15-5:00 | Explain current limitations: no guardian alert, SOS countdown, chat, Walk With Me, BLE, background tracking, or audio evidence is implemented. | Use the checklist below to record which available screens and location behavior were verified. |

### Demo safety checklist

- Do not tap an emergency call card; it can place a real call.
- Do not present placeholder pages as completed.
- Verify GPS permission and location on both devices before the demonstration.
- Do not use real private contact information in screenshots or recordings.
