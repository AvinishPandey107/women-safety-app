# Women Safety App User Manual

## Features in this build

- Firebase email/password sign-in with child and parent/guardian profile types.
- User Home with a one-tap SOS button and a clearly labeled **Safe Test Mode**.
- A visible, cancelable seven-second countdown before dispatch.
- SOS Firestore alert for the guardian email saved in the user's profile, including available coordinates, a Maps link, battery level, and GPS-speed-based motion category.
- Trusted emergency contacts stored locally, with add-by-number, import-from-device-contacts, and remove actions.
- Android direct SMS through the built-in `SmsManager` when the user grants SMS permission. If permission or native sending is unavailable, the app opens the SMS composer; the user must tap Send there.
- An ongoing, silent Android status notification while an SOS is active, if notification permission is granted.
- A locally configured four-digit PIN to end an active SOS. The initial PIN is `1234`.
- Real-time Guardian Dashboard for active alerts addressed to the signed-in guardian's authentication email. Guardians can open the location in Maps and tap **I'm On My Way**; the user's phone then vibrates twice when it receives the acknowledgment.
- Opt-in Shake-to-SOS while the user Home screen is open.
- Opt-in SOS Bluetooth advertising when an SOS is active and the phone is offline, plus opt-in Community BLE Relay scanning while the app is running. A local relay counter is shown in Safety Settings.
- GPS-anchored nearby Police Station, Bus Stop, Hospital, and Pharmacy searches.
- Existing emergency call shortcuts. These place real calls; do not tap them for a classroom test.

The app does **not** implement continuous/background GPS tracking, an Android foreground service, Walk With Me, a chat service, audio recording, voice-keyword detection, safe zones, fake calls, route breadcrumbs, or signal-loss prediction. BLE relaying does not provide a server-side link to a guardian until the victim's SOS document has synchronized to Firestore. Do not represent these as completed or rely on this app as a substitute for emergency services.

## Hardware and privacy

- **GPS/location:** Requested for nearby searches, SOS coordinates, and a helper phone's BLE relay location. Location access is foreground-only. A last-known or locally cached location may be stale.
- **Cellular/SIM:** Used for SMS when the Android permission is granted; otherwise an SMS app is opened for manual sending. Carrier delivery is not guaranteed.
- **Bluetooth:** Used only after a user opts into SOS beacon sharing or Community BLE Relay. Android may request Bluetooth and location permissions. The SOS beacon contains a short random SOS ID; relay scans upload the helper phone's coordinates, RSSI, and that ID to Firestore.
- **Accelerometer:** Shake-to-SOS is opt-in and listens only while the Home screen is open. It uses three strong shakes within about two seconds; device movement can still cause false triggers.
- **Vibration motor:** Provides a short dispatch confirmation and two short pulses when the guardian acknowledges an alert.
- **Notifications:** The ongoing status notification is silent and requires Android notification permission.
- **Microphone, camera/flashlight, and external hardware:** Not used. There is no siren, audio recording, or flashlight alert.

An SOS is a real action even when initiated in Test Mode: Test Mode labels the Firestore alert and SMS as `[TEST ALERT - NO EMERGENCY]`, but it can still send an SMS to the saved contacts. Only use phone numbers controlled by the demo team.

## Before first use

1. Install the app on Android and connect to the internet for account setup and Firebase operations.
2. On Phone B, register a Parent account using the email address that will sign in to the Guardian Dashboard. The parent profile's guardian email is its own sign-in email.
3. On Phone A, register a Child account and enter Phone B's exact sign-in email as the guardian email. Email matching is case-insensitive in the app flow; use the same email for both accounts.
4. Sign in on both phones. Selecting **Guardian Dashboard** in the Role Switcher changes the screen only; it does not switch accounts or impersonate a guardian.
5. On Phone A, open **Contacts**. Add Phone B's number as a trusted contact, either manually or by tapping a device contact. Trusted phone numbers are stored locally and are not uploaded to Firestore.
6. On Phone A, open **Safety Settings**. Verify the default PIN `1234` or save a different four-digit PIN. Enable Shake-to-SOS and/or SOS Bluetooth sharing only if the demo needs them.
7. Grant Android permissions only for features being demonstrated: location, contacts, SMS, notifications, Bluetooth scan/advertise/connect. Review the permission prompt before approving it.
8. Deploy the rules in `FIRESTORE_RULES.txt` to the Firebase project before testing the Guardian Dashboard. Ensure Firestore Authentication is enabled and the child profile's guardian email matches Phone B's signed-in email.

## Send an SOS or a safe test alert

1. Confirm the trusted contact list contains only demo-controlled numbers. Confirm Phone B is signed in to the matching guardian account and has network access.
2. On Phone A, tap **SOS - Send emergency alert** for a real alert or **Safe Test Mode** for a demonstration. Do not use the real SOS button for a classroom test.
3. A seven-second countdown is shown. Tap **Cancel alert** before it reaches zero to stop dispatch.
4. When it reaches zero, the app attempts to obtain a location and battery level, write the Firestore alert, show a status notification, and send an SMS to each saved contact. A permission request may appear.
5. If direct SMS is unavailable, review the prefilled SMS in the messaging app and tap **Send** yourself. If the device has no SIM or service, SMS may not be delivered.
6. Check the on-screen status and warnings. Phone B opens **Guardian Dashboard** to view the alert, location, battery, and motion estimate. Tap **Open in Maps** to inspect the location.
7. Phone B taps **I'm On My Way**. Phone A should receive two short vibrations after the Firestore acknowledgment arrives.
8. On Phone A, tap **End SOS with PIN** and enter the configured four-digit PIN. This changes a synced alert to `RESOLVED_SAFE` and stops the SOS beacon.

Test Mode sends the exact `[TEST ALERT - NO EMERGENCY]` header, marks the Firestore record as a test, and shows a TEST badge on the dashboard. It still uses the same SMS recipients and permissions as a real SOS. Do not send even a test message to an uninformed or uncontrolled number.

## Bluetooth options

- **Share SOS by Bluetooth when offline:** On Phone A, enable this in Safety Settings. When an SOS starts and Android reports no network, the app advertises the app-specific service UUID and a random 10-character SOS ID. The beacon stops when the SOS is ended with the PIN.
- **Community BLE Relay:** On a helper phone, explicitly enable this setting and approve Bluetooth/location permissions. While the app process is running, the helper scans for this app's service UUID, deduplicates IDs locally for 60 seconds, and submits the helper's current GPS coordinates and RSSI to `ble_relays`. There are no relay popups or sounds; Settings shows the relayed-beacon counter.
- A relay write can synchronize independently, but the Guardian Dashboard can read relay data only after the referenced SOS document exists in Firestore. Thus an offline victim's pending alert may prevent the guardian from seeing a relay until the victim reconnects. BLE is a demo relay, not a guaranteed emergency communication system.

## Nearby places and emergency calls

1. Open **Home** and scroll to **Explore LiveSafe**.
2. Tap Police Station, Bus Stop, Hospital, or Pharmacy. Allow foreground location access and enable Android Location if requested.
3. The app requests a high-accuracy fix with a timeout, then may use Android's last-known location or a cached coordinate. Verify the location shown in Google Maps; cached coordinates may be stale.
4. The emergency call cards place real calls to their displayed numbers. Do not tap them during a demonstration.

## Five-minute, two-phone college demonstration

Use test accounts and phone numbers controlled by the demo team. Ensure both devices have working internet, and do not call emergency services.

| Time | Phone A - User | Phone B - Guardian |
|---|---|---|
| 0:00-0:45 | Sign in as the Child account and show the Home SOS and Safe Test Mode buttons. | Sign in with the Parent account whose email is saved as Phone A's guardian email. |
| 0:45-1:30 | Show trusted contacts and verify Phone B's controlled number is present. Show the default or chosen PIN and enabled opt-ins in Safety Settings. | Open Guardian Dashboard; explain that the view switcher does not change account identity. |
| 1:30-2:00 | Tap **Safe Test Mode**. Show the visible seven-second countdown, then let it dispatch. | Keep the dashboard open and wait for the test alert. |
| 2:00-3:00 | Show the status notification and test result. If Android opens the SMS composer, review the `[TEST ALERT - NO EMERGENCY]` message and tap Send only to the controlled Phone B number. | Confirm the TEST badge, coordinates/battery/motion fields, and open the location in Maps. |
| 3:00-3:45 | Wait for the alert acknowledgment. | Tap **I'm On My Way**. |
| 3:45-4:15 | Verify the two acknowledgment vibrations and end the test SOS using the PIN. | Confirm the active alert disappears after the resolved update syncs. |
| 4:15-5:00 | Optionally show nearby-place search or demonstrate opt-in Shake-to-SOS/BLE settings without triggering a real alert. | Discuss permissions, SMS/network limitations, and the BLE sync limitation. |

### Demo safety checklist

- Use **Safe Test Mode**, not the real SOS button.
- Use only Phone B or another explicitly controlled number as an SMS recipient.
- Ensure rules are deployed and the guardian email exactly matches the signed-in Phone B account.
- If an SMS composer opens, do not tap Send unless the recipient and test label are verified.
- Do not tap the emergency call cards.
- Verify cached coordinates in Maps; do not treat them as live if they may be stale.
- BLE is optional and its relay may not appear in the dashboard before the victim alert synchronizes.
