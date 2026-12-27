# Paper Racers: notes for whoever works on this next

A papercraft racing game for Android, in Godot 4.4.1 (GL Compatibility). Sister game to Paper Rally.
`docs/PLAN.md` says how every part works and why.

## Always ask

- **New tracks and the championship.** Whenever a track is added, ask the owner before release: should it go into a new
  cup, into one of the cups there already are, or into neither? "No" is a fine answer, but the question must be asked.
  The cups are in `scripts/race/championship.gd`, five races each; every track so far is in exactly one of them, except
  Turbine Hall, which is the Grand Final (opens once all five cups are won).
- **Free or paid.** The game is free with one "Full game" purchase; `scripts/unlock.gd` alone says what is free (`docs/RELEASE.md`).
  New cars and tracks are paid unless the owner says otherwise. After a menu change run `tools/unlock_check.gd`.
- Before a larger piece of work, ask what is unclear, as multiple choice questions in plain language.

## Rules learned the hard way

- Never turn on the engine's own glow, colour adjustments or 3D scaling: together with MSAA it leaks a framebuffer every frame and
  the phone closes the game after a few minutes. Colour grading is `grade.gdshader`, halos are `flare.gdshader`.
- Keep `shaders/paper.gdshader` small. The phone's shader compiler crashed on a larger one.
- Never set `volume_db` on a sound that is playing. Use `LoopPlayer.loud` or the volume of the bus.
- Drawing circles and lines every frame on a canvas makes a new buffer each time. Use a texture.
- A new or changed track, or a change to how cars drive or jump: run whole races on it both ways, on easy and hard.
- Animals have no collision: never put one, or let one walk, where a car can drive (road, run-off and the rough beside it).
- The Play upload key and its password never go in the project.
- No secrets in the project: no keys for Meshy, ElevenLabs or anything else.
- Build the app only with `tools/build_apk.sh <godot>` (after `tools/setup_android_build.sh`, once per checkout). It checks that
  billing, the controller motors and the photo album are inside: from 0.23.0 to
  0.25.3 they were missing, because the wrong export preset was used.
- A quiet controller is a healthy one: it says nothing while a button is held still. Never let go of it, restart it or release its buttons
  because it is silent (`scripts/race/pad_feel.gd`).
- A controller can come back under another number in the middle of a press. Whatever was held under the old number must be released.
- Two threads must never loop over the same `const` list (`for x in LIST`): Godot passes the values through one shared slot and each thread gets
  the other's. Use a `static var`. Dictionaries and `LIST[i]` are fine. The dents are worked out on another thread (`scripts/car/dent_job.gd`).
