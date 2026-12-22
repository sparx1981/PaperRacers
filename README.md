# Paper Racers

A papercraft circuit racing game for Android, made with Godot 4.4.1. See [docs/PLAN.md](docs/PLAN.md).

**Now:** step 1, the driving feel. One test circuit, one car, lap times, a gap jump and drifting.

| Action | Touch | Keyboard | Controller |
|---|---|---|---|
| Steer | `<` `>` | A D / arrows | left stick |
| Gas / brake | GAS / BRAKE | W S / arrows | triggers, A / X |
| Drift (handbrake) | DRIFT | Space | B |
| Change zoom | VIEW | Z | Back |
| Reset | RESET | R | Y |

## Develop

- Run: `godot --path .`
- Two-lap test without drawing: `godot --headless --path . -- --laps-test`
- Build: `godot --headless --path . --export-debug "Android" build/PaperRacers-test.apk`

The car models, paper shader, scenery pieces, car list and tyre model come from
[Paper Rally](https://github.com/sparx1981/Rally).
