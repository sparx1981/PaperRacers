# Releasing on Google Play

Status: plan only, nothing built yet. Follows Paper Rally (`docs/monetisation.md` there).

## Decided by the owner

Free download, one in-app purchase "Full game" at GBP 1.49. No ads, no subscription.

| | Free | Full game |
|---|---|---|
| Cars | Ventura, Marten, Sandhopper | all 38 |
| Tracks | Autumn Lake, Desert Canyon, Snowy Pass (`lake`, `canyon`, `pass`), one way round | all 26, both ways |
| Ways to play | race | also time trial, knock-out, championship and Grand Final |

The owner has a Play developer account with an app already public.

## Proposed, not yet confirmed

- Free players keep everything that is not listed above: all difficulties, weather, settings, controllers, photo mode, replays,
  and the paint shop for the three free cars.
- Package name `com.paperracers.game` and product ID `paper_racers_full_game`. Neither can be changed after the first upload.
- One offer after the first finished free race, as in Paper Rally.

## Work

1. `Unlock` autoload, copied from Paper Rally and cut to this table: the only place that says what is free. Padlocks in the menus,
   an unlock card with price and "Restore purchase", and a last check when a race starts. Test builds get a free/full switch
   that release builds ignore.
2. Google Play Billing plugin (`addons/GodotGooglePlayBilling`, from Paper Rally).
3. App bundle: move to the Gradle build (target API 36, as Paper Rally), with the controller motor and photo album code still
   inside. `tools/build_apk.sh` keeps its checks; a second script builds the signed `.aab`.
4. Upload key, kept outside the project.
5. Store page: description saying what is free, screenshots, feature picture, privacy policy, age rating, data safety.
6. Internal testing: buy, cancel, restore after reinstalling, refund.

## To check before release

- ElevenLabs sounds and Meshy models were made on plans that allow selling.
- Whether Play Console asks for a closed test (12 testers, 14 days) for this app: it depends on the age and type of the account.
