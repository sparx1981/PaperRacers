# Releasing on Google Play

Status (0.33.0): the free/paid lock, the purchase and the app bundle are built. Store text and privacy policy are drafted in
`docs/store/`. Follows Paper Rally (`docs/monetisation.md` there). The purchase has not been tried: that needs the app in Play.

## Decided by the owner

Free download, one in-app purchase "Full game" at GBP 1.49. No ads, no subscription.

| | Free | Full game |
|---|---|---|
| Cars | Ventura, Marten, Sandhopper | all 38 |
| Tracks | Autumn Lake, Desert Canyon, Snowy Pass (`lake`, `canyon`, `pass`), one way round | all 26, both ways |
| Ways to play | race | also time trial, knock-out, championship and Grand Final |

The owner has a Play developer account with an app already public.

Also decided: free players keep all difficulties, weather, settings, controllers, photo mode, replays and the paint shop for
the three free cars. Package `com.paperracers.game`, product `paper_racers_full_game` (neither can change after upload).
One offer after the first finished free race.

## How it is built

- `scripts/unlock.gd` is the only place that says what is free. `tools/unlock_check.gd` checks it.
- On anything but Android the game is fully open; `-- --free` gives the free game for checks and screenshots.
- A test build starts as the free game: Settings, More, "Version for testing" switches. A release build has no switch.
- `tools/setup_android_build.sh` once per checkout, then `tools/build_apk.sh <godot>` (test) or
  `tools/build_apk.sh <godot> release` (the signed `.aab`).

## Owner's steps

1. Make an upload key and keep it (and its password) safe, outside the project:
   `keytool -genkeypair -v -keystore paperracers-upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000`
2. Play Console: create the app, accept Play App Signing.
3. Fill in the store page and forms from `docs/store/listing.md`; put `docs/store/privacy.md` at a public web address.
4. Upload the `.aab` to internal testing (Play only allows creating in-app products once a build with billing is uploaded).
5. Create and activate the product `paper_racers_full_game` at GBP 1.49. Add yourself as a licence tester.
6. Test: buy, cancel, reinstall and restore, refund. Then production.

## To check before release

- ElevenLabs sounds (engines included) and Meshy models were made on plans that allow selling.
- Whether Play Console asks for a closed test (12 testers, 14 days) for this app.
