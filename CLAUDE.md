# Paper Racers: notes for whoever works on this next

A papercraft racing game for Android, in Godot 4.4.1 (GL Compatibility). Sister game to Paper Rally.
`docs/PLAN.md` says how every part works and why.

## Always ask

- **New tracks and the championship.** Whenever a track is added, ask the owner before release: should it go into a new
  cup, into one of the cups there already are, or into neither? "No" is a fine answer, but the question must be asked.
  The cups are in `scripts/race/championship.gd`, five races each; every track so far is in exactly one of them, except
  Turbine Hall, which is the Grand Final (opens once all five cups are won).
- Before a larger piece of work, ask what is unclear, as multiple choice questions in plain language.

## Rules learned the hard way

- Never turn on the engine's own glow, colour adjustments or 3D scaling: together with MSAA it leaks a framebuffer every frame and
  the phone closes the game after a few minutes. Colour grading is `grade.gdshader`, halos are `flare.gdshader`.
- Keep `shaders/paper.gdshader` small. The phone's shader compiler crashed on a larger one.
- Never set `volume_db` on a sound that is playing. Use `LoopPlayer.loud` or the volume of the bus.
- Drawing circles and lines every frame on a canvas makes a new buffer each time. Use a texture.
- A new or changed track, or a change to how cars drive or jump: run whole races on it both ways, on easy and hard.
- Animals have no collision: never put one, or let one walk, where a car can drive (road, run-off and the rough beside it).
- No secrets in the project: no keys for Meshy, ElevenLabs or anything else.
