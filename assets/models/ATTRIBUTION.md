# Models

`cabin.glb`, `rocks.glb`, `jetty.glb`, `tug.glb`, `trawler.glb`, `forklift.glb` and `lighthouse.glb` were generated for
Paper Racers with [Meshy](https://www.meshy.ai) (text to 3D, December 2026) on the project owner's account. Base colour
images reduced to 512 pixels.

`beasts/*.res` (cow, horse, sheep, goat, rabbit, fox, bear, stag, gorilla, chimp, flamingo, pig, swan, dolphin) were
generated the same way and then rebuilt by `tools/beasts.py` and `tools/beasts.gd` into 560 to 1,500 flat facets of
coloured card, with the legs, neck and tail marked so that `shaders/beast.gdshader` can move them. No pictures to load.

`statues/*.res`: two sources, both rebuilt into flat facets of coloured card by `tools/statues.gd`.

- `jackal`, `king` (Pharaoh's Run), `plane` (Frozen Shelf), `bones` and `bones_far` (Pharaoh's Run and Dusty Gulch) were generated with Meshy in
  December 2026 on the project owner's account and cut down by `tools/statues.py`.
- `guardian`, `stump` (jungle), `toycar`, `duck`, `jack`, `top`, `yarn` (desk), `raptor` (quarry), `coffin`, `canopic` (pyramid),
  `wreck`, `chest`, `turtle`, `shark` (beach) come from Marblix (Maze3D), the owner's own game, by way of `tools/marblix.py`.

`assets/fittings` (the bolted-on parts of the detailed car and their two pictures) comes from Paper Rally, the owner's own game:
`hopper_exterior_fleet_high` and `hopper_exterior_high`.
