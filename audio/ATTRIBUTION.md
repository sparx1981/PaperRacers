# Audio

Every sound and every piece of music was made for this game with ElevenLabs (Sound Effects v2 and Eleven Music),
then trimmed, levelled and cut into loops.

- `hits/`: short sounds. A name ending in 2 or 3 is another take of the same sound; the game picks one at random.
- `loops/`: sounds that go round for ever. The three engine layers were recorded at 136.8, 117.3 and 123.0 Hz and are kept in tune by `scripts/audio/engine_sound.gd`.
- `music/`: one tune for the menus and two for each level, one for each station of the car radio. Singing was taken out with Demucs. Where each goes back to at its end is in `scripts/audio/jukebox.gd`.

# Other things made by others

Fonts in `assets/fonts` (Caveat, Roboto, Roboto Condensed, Saira Stencil One) are under the SIL Open Font License, see the OFL files beside them.

Road, gravel and ground textures in `assets/textures` come from Paper Rally (the fine tarmac and gravel relief maps were made with SubCraft).
