# Paper Racers

A papercraft circuit racing game for Android, made with Godot 4.4.1. See [docs/PLAN.md](docs/PLAN.md).

**Now:** step 3, the look: the circuit is dressed as an autumn lake, with Low, Medium and High scenery settings.
Racing: one circuit with two big jumps, a bridge, hills and places to run off the road; races of 1, 3 or 5 laps against 7 computer cars
(easy, medium, hard) and a time trial against your best lap.

| Action | Touch | Keyboard | Controller |
|---|---|---|---|
| Steer | `<` `>` | A D / arrows | left stick |
| Gas / brake | GAS / BRAKE | W S / arrows | triggers, A / X |
| Drift (handbrake) | DRIFT | Space | B |
| Change zoom | VIEW | Z | Back |
| Reset | RESET | R | Y |
| Pause | MENU or back | Esc / P | Start |

## Develop

- Run: `godot --path .`
- Simulate a race without drawing: `godot --headless --path . -- --race-test=medium` (or `easy`, `hard`)
- Build: `godot --headless --path . --export-debug "Android" build/PaperRacers-test.apk`

The car models, paper shader, scenery pieces, car list and tyre model come from
[Paper Rally](https://github.com/sparx1981/Rally).
