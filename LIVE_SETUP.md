# WATTNEX + VoxHome live readings

What changed (everything else in the app is as you had it):

| File | Change |
|---|---|
| `lib/live.dart` | NEW. Reads `/voxhome/live` from Firebase every second, sends relay commands to `/voxhome/control`. Firebase URL is already filled in. |
| `lib/main.dart` | Relay channels 1-4 are mapped to LED 1, Fan 1, TV 1 and Bore Motor (BM 1). While VoxHome is live, those 4 show real voltage, current, power, kWh and ON/OFF everywhere in the app (overview, appliances, analytics, alerts, history, reports). The rest stay sample data. Added: live status chip (green "Live · VoxHome" / red "VoxHome offline"), a "VoxHome live" card at the top of Overview (live watts, temperature, humidity, distance, each relay), and an ON/OFF switch on the detail page of each live appliance. |
| `pubspec.yaml` | Added `http: ^1.2.2`. |
| `android/app/src/main/AndroidManifest.xml` | Added the INTERNET permission (the old APK had none). |

To change which appliance each relay feeds, edit `kLiveApplianceIds` in `lib/live.dart`.

## Build the new APK
```
flutter pub get
flutter build apk --release
```
The APK is in `build/app/outputs/flutter-apk/app-release.apk`. Install it on the phone.

## Test
1. ESP32 running `VoxHome_WattNex_ESP32.ino` (demo mode is fine) and showing `push 200`.
2. Open WATTNEX: the chip turns green "Live · VoxHome" within 2 seconds and the Overview shows the VoxHome live card.
3. Appliances > Fan 1 > flip the switch: the ESP32 Serial Monitor prints `relay 2 -> ON/OFF`.
