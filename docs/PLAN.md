# Paper Racers: plan

Status: draft. No game code yet.

## The game

- **Platform:** Android, Godot 4.4 (as Paper Rally).
- **Look:** folded paper, richer than Paper Rally: bold colours, dense trees, shiny wet roads.
- **Camera:** one view, high and tilted, following the player's car
  and turning slowly with it.
- **Modes:** lap racing against the computer, and time trial.
- **Features:** drifting with smoke and skid marks, hills and jumps, rain, snow and night.
- **Scope:** many new, twisty tracks in the style of the reference videos. Police chase is not in the first version.
- **Reuse from Paper Rally:** cars, driving physics, computer drivers, sounds, controls, paper style.
- **Originality:** the reference videos show another developer's game (Imphenzia's NO PLATES).
  We take the view and style of racing as inspiration. Our name, cars, art, tracks and music are our own.

## Notes from the reference videos

Sizes are judged by eye from still frames of edited footage with a moving, tilted camera.
Treat them as rough (they could be out by half). "CL" means one car length, about 4 m.

### Camera
- Tilted roughly 50 to 65 degrees down from the horizon.
- Zoomed well out: about 25 to 40 CL (100 to 160 m) across the screen.
  Paper Rally's Chase view shows about 14 CL.
- In the first video the view **rotates with the car**, slowly and smoothly (about a quarter turn
  over 7 seconds in one sequence). Other shots hold a steadier heading.
- Height and zoom vary between shots, with some wide establishing views.

### Track
| Item | Videos | Paper Rally circuits |
|---|---|---|
| Road width | 3 to 4 CL (12 to 16 m) | mostly 11 to 18 m |
| Hairpin radius (centre of road) | 2 to 2.5 CL (8 to 10 m) | tightest 13 to 25 m |
| Sweeper radius | 5 to 8 CL (20 to 30 m) | 30 to 90 m |
| Straights | mostly short, the longest about 20 CL (80 m) | often 150 to 450 m |
| How often the road turns | about every 1 to 2 seconds | 5 to 11 corners in 1 to 1.5 km |

- Layouts fold back on themselves: neighbouring sections share a wall.
- Hairpins and S-bends often come in chains of three or more.
- Several height levels, banked bends, dips and rises, bridges and over/under crossings.
- **Paper Rally's circuits are far more open than the videos.** They would not give this style as they are.

### Jumps and gaps
- Kicker ramps with orange lip stripes and a painted arrow.
- Gap jumps of about 3 to 6 CL (12 to 25 m), some over another part of the track, water or a drop.
- Small crests and hops of about 1 CL of air.
- Paper Rally already has table jumps of 22 to 26 m and one 30 m gap.

### Style of racing
- About 8 or 9 small cars, often in a tight pack with contact.
- Loose, drifting handling with long smoke trails.
- Skid marks build up on the road. Puddles splash and leave wheel trails.
- Dirt and mud sections mixed with tarmac, edged with tyre stacks.
- The coloured driving lines and name tags in the fourth video are the developer comparing
  computer drivers, not a game feature we plan to copy.

### Edges and details
- Red and white kerbs along most of both sides, with grey walls behind.
- Tyre stacks and wooden fences on dirt sections.
- Chequered start line, painted road words and arrows, graffiti on walls and rock faces.

### Scenery density
- Very dense. Ground is covered in grass tufts, flowers or fallen leaves.
- Very roughly 25 to 60 trees and large bushes on screen, in clusters with some clear ground.
- Trees overhang the road and sometimes hide cars.
- Rocks, cliffs and water fill much of the space between track sections.

### Locations seen
Autumn lakeside (rain and night), green cliffs with lakes, tropical beach and shallows, red rock
canyon, snowfield, waterfall gorge, flower meadow with fences and a stream, a railway with a
passing train, a pit lane area.

## Scenery: videos against pop-up paper

Paper Rally has two settings: pieces unfold as they come into view, or everything stands still and
is drawn in batches (much cheaper). A zoomed-out camera puts far more on screen than Paper Rally
does, so animating every piece is likely too heavy for phones. This has not been measured.

Chosen: **scenery unfolds as you drive, with less of it** than the videos show.
1. **Ground** (grass, flowers, leaves): printed on the ground or batched, never animated.
2. **Trees, rocks, buildings, crowds:** unfold as they come into view. Fewer than in the videos; the
   number is set by testing speed on a phone.

Trees near the road fade or stay short so they never hide the player's car.
Density is a graphics setting (Low, Medium, High).

## Tools

| Tool | Planned use | State in this cloud session |
|---|---|---|
| ElevenLabs | Engine, skid and crash sounds, music, menu voice | Connected. About 119,000 credits left when checked |
| Meshy | 3D models such as landmarks and props | Service reachable, but no API key is set |
| Blender | Cleaning up and shrinking models, paper-style folding | Not installed. Available to install as a Python package (not tried) |
| SubCraft | Painting textures on models | A desktop app in `sparx1981/subcraft`. Would need building; unattended use not tried |

Most Paper Rally scenery is built in code, which stays the default. Generated models must be made to
look like cut card and be light enough for phones. Ask before spending credits on a batch.

## Build order

| Step | Result |
|---|---|
| 1. Feel | One twisty test circuit with the camera, driving, drifting and a jump. Measure phone speed with dense scenery. |
| 2. Racing | Computer rivals, laps, positions, time trial |
| 3. Look | Richer paper style and the scenery layers on that circuit |
| 4. Tracks | New twisty circuits across the locations |
| 5. Conditions | Rain, snow, night |
| 6. Finish | Menus, sound, speed tuning, test app |

## Assumptions

8 cars per race, 3 laps by default, touch, tilt or controller steering.

## Open questions

1. Where to use Meshy, ElevenLabs and Blender first.
2. Whether the Android app can be built and tested in the cloud session (to check in step 1).

## Surfaces

Realistic surfaces on the Paper Rally recipe (grain, relief map, wear): tarmac, gravel and grass are in.

Later: mud, gravel, sand and snow that deform as cars drive over them, seen from above. Paper Rally's
`track_write` and `track_depth` shaders are the place to start.

## Weather and levels

Built on the autumn lake first: rain, fog, snow and night (`scripts/world/weather.gd`), picked before a race.
Snow takes wheel tracks by graphics setting: piled grooves (High), grooves (Medium), flat (Low).

Circuits are data in `scripts/world/tracks.gd`; hills come from `terrain.gd` and the mountain's own scenery from `mountain.gd`.

Next, the tracks, each with its own weather:

- Red Canyon: **built in 0.13.0**. A dirt figure of eight in bright sun: a double hump, a card ramp that jumps the track over
  itself, a steep climb to a plateau, a leap over a dry canyon, a rock arch, grandstands and pits. Chalk graffiti on the road
  and on card walls (`tools/graffiti.py`).
- Snowy mountain pass: **built in 0.12.0**. Hairpins up from a ski village, a tunnel whose roof folds open round the car,
  a gorge jump, a high timber bridge and a sweeping descent, with ice patches and a few open edges. It is always snowy underfoot.
  0.14.0 made the ice far slipperier and added igloos and snowmen that burst when hit.
- Foggy Forest: **built in 0.14.0**. Dark tarmac with three muddy stretches (`mud` in tracks.gd): three humps off the line, a steep
  climb, a log ramp over a misty river, a hollow fallen tree that unfolds ring by ring, two humps on the ridge and a plunge
  beside a graffiti rock wall. Trees lean over the road and hide a car for a moment, as in the videos. Fog lies in the hollows
  (`hollows`) and the air between them is clear. Its scenery is in `forest.gd`.
- Rainy Harbour: **built in 0.15.0**, in the rain and at night. Tarmac, bumpy cobbles by the warehouses, a boarded pier, container
  roofs and a ship's steel deck (`paving` in tracks.gd; cobbles and boards grip a little less). A crane carries a container over the
  road as you drive under it, the road boards a cargo ship and leaps 28 m off its bow, and a second 26 m jump crosses the harbour
  mouth. Quays are rectangles (`quays`) standing in the sea; four short open edges drop into it. Lamps, neon signs and boats all
  light the wet ground through the lamp map (`glows`, `sheds`, `Harbour.masts`). `scripts/world/harbour.gd` holds what is only here.
- City Run: **built in 0.16.0**. From fields, over an opening bridge, through a suburb and into tall neon streets, out again on a
  raised motorway. A rooftop jump, an underpass whose roof folds open, a metro train on its viaduct, police cars waiting in a side
  street and a helicopter with a searchlight. It starts at sunset and gets dark as the race goes on (`dusk` in tracks.gd,
  `Weather.darken`): lamps, windows and signs come on one after another. `city.gd` lays out the town, `tower.gd` folds the buildings,
  `city.gdshader` lights the windows and signs (drawn by `tools/neon.py`).
  The soft light round signs and lamps is flat halos (`halo.gdshader`), not a full-screen effect, to keep the phone fast; the low sun
  flares in the lens (`lens_flare.gd`). "Glow and lens flare" in the settings turns both off.

Also in 0.16.0: settings have two pages. "Sound and feel" holds vibration on or off with a strength slider, and Jump zoom, a test
setting that closes the camera in on the car while it is in the air. The track page slides sideways, ready for more levels.

## The level queue: the first twenty

Asked for on 22 December 2026. "Asked" levels come from the project owner; "idea" levels were suggestions, agreed the same night.

| # | Level | Weather | What makes it different | From |
|---|---|---|---|---|
| 1-6 | Autumn Lake, Snowy Pass, Red Canyon, Foggy Forest, Rainy Harbour, City Run | clear, snow, clear, fog, rain at night, sunset into night | Built | asked |
| 7 | Stadium | sunset into night | Built: Thunder Stadium. Jump over parked cars, crossover jump, banked corner, moving crowd, fireworks | asked |
| 8 | Beach Side | clear | Built: pier jump, shallows, dunes, promenade, funfair | asked |
| 9 | Hill Climb | fog at the top | Built (0.18.0): hairpins all the way up, a summit, one long way down | asked |
| 10 | Greek Cliffs | clear | Built (0.18.0): white village, blue domes, narrow lanes, sheer drops to the sea | asked |
| 11 | French Lakes | clear | Built (0.18.0): lakeside roads, stone bridges, vineyards, poplar avenues, a chateau | asked |
| 12 | Mud Bowl | rain | Built (0.18.0): a second stadium: all mud, deep ruts, table-top jumps | idea |
| 13 | Jungle Temple | rain | Built (0.18.0): rope bridges, a waterfall to drive behind, ruins | idea |
| 14 | Volcano | clear, glowing dusk | Built (0.18.0, reworked 0.19.0): magma rivers to jump, fires, spouts, steam vents, hot air, basalt cliffs, falling ash | idea |
| 15 | Blossom Valley | clear | Built (0.18.0): cherry trees, red gates, paper lanterns, arched bridges | idea |
| 16 | Night Funfair | night | Built (0.18.0): a roller-coaster crossover, a big wheel, coloured lights | idea |
| 17 | Quarry | fog | Built (0.18.0): terraces, conveyor belts, huge trucks, blasting | idea |
| 18 | Old Airfield | rain | Built (0.18.0): wide and fast, hangars, jumping a parked plane | idea |
| 19 | Northern Lights | snow, night | Built (0.18.0): a frozen lake: ice nearly everywhere | idea |
| 20 | The Desk | clear | Built (0.18.0): the finale: a giant craft table, with rulers for ramps, books, scissors and glue | idea |

The track page has four tabs of five: Countryside, Mountains, Far shores, Town and show. All levels are open; winning them one
after another is still to be agreed.

Each level from 9 on is one file in `scripts/world/places/`, built on `place.gd`: its land, colours, road surfaces, plants, set
pieces, moving things and sounds. Keep the driving view under about 1.1 million triangles.

## From the second set of reference pictures

Seen: steep drops beside rock faces, stacked levels, ramps, double hills, trees hanging over the road, tyre walls winding
through grass, chalk graffiti on ramps and retaining walls, kerbs that run right round a bend.
- In Red Canyon: graffiti, the double hump, the steep climb, stacked road.
- In Foggy Forest: the steep drop beside a graffiti wall, double and triple humps, trees over the road, kerbs round the bends.
- Since 0.14.0 a car leaves the ground over any brow that falls away faster than it can drop (`Car._crests`), not only at ramps.

## When the game stops by itself

`scripts/black_box.gd` notes what the game is doing in `user://last_run.txt`. If the last run did not end properly, the next
launch shows those notes and the reason Android gives. Nothing leaves the phone.

**Never turn on `Environment.adjustment_enabled`, glow, or 3D scaling while MSAA is on.** On phones Godot 4.4.1 then sets up a
new framebuffer in every drawn frame and never frees it (`RenderSceneBuffersGLES3::_check_render_buffers`; fixed upstream in
4.8 by pull request 124643). After a minute or two the graphics driver has no memory left and the game stops: reports from the
phone show `scudo reportMapError` under `libGLESv2_adreno.so` in the drawing thread. This was in the game from 0.10.0 to 0.19.0.
The colour moods are laid on by `Grade` (`scripts/world/grade.gd`) instead. The notes now say how much memory the whole app
holds and in how many pieces; Android stops an app at 65,530 pieces.

Things drawn with `draw_circle` or `draw_polyline` in every frame make the driver set up new buffers each time: use a picture.

Never set `volume_db` on a sound that is playing. In Godot 4.4.1 the sound thread may still be reading the memory the main
thread then frees (godotengine/godot pull request 126635), and at 120 frames a second that stops the game sooner or later.
`LoopPlayer` (`scripts/audio/loop_player.gd`) gives each loop a mixer channel of its own: set `loud` on it instead. One-off
sounds are stopped before their volume is changed.

## Making the jumps (since 0.19.0)

A ramp helps a car only while it is on the ramp, and only if it arrives at 72% of its own top speed or more (rivals 55%), so a
slow approach falls short. `ease` on a jump in `tracks.gd` lowers that where the run-up is short. The far edge is real: a car
that is more than `Track.EDGE` below it hits it and falls.

## Fire, smoke and grass

`place.gd` has `blaze` (fires that burn all the time), `plume` (steam, sparks, spouts, smoke) and `meadow` (grass that leans in
the wind). Each is one mesh, or a few, moved by a small shader. The wavering air over the magma re-reads the picture, so it is
only drawn on High. A shader that picks a pattern from where a thing stands needs a fixed `number` if the thing moves.

## Things that happen (since 0.20.0)

`scripts/world/shows.gd` holds what each level puts on when the player comes by (`BILL`, by theme): something that rolls along
beside the road, a slide of rock, snow or lava, a tree that falls into an arch, a dragon, jets, a banner plane, a monster truck
that jumps the race, magma bubbles. Each looks for its own room beside the road, so a circuit may change shape. Stadium,
funfair, harbour and city have their own events instead.

`scripts/world/railway.gd` lays a straight line on a viaduct over the lake, French lakes, canyon and desk circuits (`LINES`).
Keep its crossings away from jumps. The train is sent off so that it crosses as the player gets there, and hurries or dawdles
to be on time.

`scripts/world/hearths.gd` is all the chimney smoke of a level in one draw. A builder that makes a chimney adds its top to
`hearths`; each fire is lit for part of a slow cycle, more often where it is cold.

`scripts/world/herd.gd` and `shaders/beast.gdshader` walk the Meshy animals without bones: `tools/beasts.py` finds the legs by
which corners hang together and `tools/beasts.gd` stores the height of the hips. `Herd.stride` ties the step to the pace.

Big pieces set down with `put` look for level ground when the slope would bury them.

Cars that fall in at the same place come back in different lanes, and the rivals' cranes take turns.

## Reverse layouts, cups, views and radio (since 0.21.0)

A circuit's name with a "~" after it ("lake~") is the same lap run backwards. `Track` turns the corner list round and moves the
start line so that it stays in the same place; ramps go to the far side of their gaps. Where the run-up is too short that way,
the jump in `tracks.gd` has a `back` with a ramp of its own. Anything in the scenery that asks for left or right multiplies by
`track.hand`, and lap distances written for the usual direction go through `track.turned`. Best laps and ghosts are kept apart.

`scripts/race/championship.gd`: five cups, one for each page of the track book, five races of three laps each. The weather and
hour are the circuit's own and cannot be changed. The car, the seven rivals and how hard they drive stay the same for the whole
cup. 10, 8, 6, 5, 4, 3, 2, 1 points. The top three open the next cup. Any race can be run again and the better result counts.
Kept in `user://championship.cfg` after every race.

Six views: four from above and two chases (`chase_camera.gd`). A chase drops down behind the car to go under a bridge of the
same lap (`Track.covered`).

The radio (`jukebox.gd`) has two stations for each level and off. No tune has singing in it.

Cars standing about in the scenery (`parked.gd`) are the garage's own cars with the smallest folds left out.

The app is built for 64-bit phones only, which saves about 25 MB.

## Closer cameras, closer looks (since 0.22.0)

**Picture settings.** `look.gd` knows Low, Medium and High as fixed mixes and Custom as anything else. Each effect has a switch of
its own: colour mood, soft glow, sun flare and rays, shiny reflections, wavering heat. Low has none, Medium colour and glow, High all.
Colour mood is on every level, soft glow wherever it is dark, the sun flare on every level with a sun, sunbeams on the six wooded
ones, reflections on every car and on any wet road, heat over the volcano's magma. They are `grade`, `halo`, `lens_flare.gd`,
`sunbeams.gd` and `shine.gd`, each with a small shader of its own; none uses the engine's glow or colour adjustments (see
"When the game stops by itself").

**Movement.** Cars are drawn between two steps of the physics, or a chase view shakes although the game runs fast. The chase camera
looks ahead along the lap for bridges and comes down in one long sweep.

**Knock-out race.** `race.knockout`: every 30 seconds (`Race.EVERY`) the car in last place is out, until one is left, so it takes three and
a half minutes on any track. A car that is out leaves `entries` for `out`, so nothing that goes through the cars finds it any more, and
`paper_fold.gd` turns it into a sheet of paper that folds up and flutters off. If it is the player's, the leader is shown
(`main._knockout`; `car` is then a rival's, and `_is_out()` keeps the controls, the touch buttons and the vibration off it).

**Replays.** While a race, a knock-out or a cup race is run, `replay_tape.gd` writes down thirty times a second where every car is, and in
between what happened: knocks, landings, falls, cars put out (about 1 MB a minute, at most 15 minutes, until 5 seconds after the results).
"Watch replay" on the results page builds the same grid again and `Race.play` moves the cars along the tape instead of racing them. Dents,
loose parts, scattered bales, splashes and the crane come from the same code as in the race. Forward is quick; back starts afresh and skips
ahead, because nothing that was bent can be unbent. A jump into the middle of a fall goes to its start. `replay_show.gd` is the bar and the
cameras: trackside, helicopter, low chase, on the car, and a director who cuts between them. A trackside camera looks for a spot clear of road,
hills, bridges and the stadium's flames; where there is none, and under roofs, the chase takes over. No slow motion, as asked.

**Paint shop** (0.28.0, "Paint" on the car page; `paint_shop.gd`, `paint_job.gd`, `paintwork.gd`, `stickers.gd`). Every car keeps three
designs beside its original: 24 colours for body, roof, two stripes and wheels, a number from 1 to 99, sixteen patterns and sixteen stickers in set
places (roof, bonnet, doors, back). Kept in `user://paint.cfg`; a design holds only what differs from the works' car and is merged into the player's own
car in `Race.setup`, so replays, ghosts and photographs show it. Nothing in it touches how a car drives.
- Patterns and stickers are flat shapes clipped to the triangles of the bodywork, seen from above and from each side, and added to the car's mesh. So they
  fit every body, bend with dents, and cost no extra draw call, texture or shader. The far-away copy of the car gets them whole.
- Which triangles are bodywork is found by building the shell once in a colour nothing else has.
- Eight patterns and eight stickers are free; the rest are won by races (any mode but time trial) or cups: `PaintJob.PRIZES`. The results page says so.
- A rival whose body is close to the colour the player has chosen gets another colour (`PaintJob.keep_apart`). Pace and names stay the same.
- A sticker can be turned in steps of 15 degrees ("turn_door" and so on in the design). The far door gets the turn mirrored, so both lean towards the nose.
- After adding a car style: check its stickers have room (`Paintwork.NO_ROOM`).

**Turning the car** (0.30.0, `car_preview.gd`). On the car page and in the paint shop a finger turns the car. It runs on after a flick and stays as it
was left; another car brings the pose and the gentle sway back.

**Benchmark** (0.30.0, Settings > Picture > Benchmark; `benchmark.gd`). The computer drives Autumn Lake, City Run and Rainy Harbour on Low, Medium and
High, always in the same car and camera: 18 seconds each, with 8 seconds' rest on a still page before each. Each track starts with another setting, so
heat is shared out. Meanwhile `main.gd` saves no settings, nothing shakes, and the player's own settings come back at the end. Pause, Back or leaving the
app stops it, and a stopped run is not kept. The result is in `user://benchmark.cfg`; "Copy report" adds draws and triangles.

**Controllers.** `pad_feel.gd` and `tools/pad_motor` feel for the motors over USB without taking the buttons away. A controller
says something only when something changes, so holding the brake at a standstill is silence too: **never** let go of it, restart it or
switch the shaking off because it is quiet (the game did until 0.25.3, and that is what killed the buttons). If only the motors stop
answering they are asked again after 2, 6 and 20 seconds. The car is driven by what Android's
window sees (`PadFeel.hands`), not by the engine's count: Android may take the controller away for a moment and give it back under
another number, and a brake held just then stayed on for good. What it saw is in `user://pad_report.txt` and behind "Copy report".

**Engines.** `engines.gd` has four, made by `tools/engines.py` out of ElevenLabs takes: flat four, five-cylinder, twin cam, modern
rally. The car decides, or the player does in the sound settings. Nine loops of each run together in step and only their loudness
and speed change.

**Paint on the road.** `chalk.gd` cuts a picture into the road's own half-metre strips, so it goes over every hump. `paint.gdshader`
is the road's surface shader with the picture on top: it takes the relief of the ground, breaks up on loose ground, wears off
under wheels and lies under a dusting of snow.

**Where surfaces meet.** After Paper Rally's `road_patch`: the looser one lies over the harder and thins out unevenly over 6 to 15
metres (`_joins`, `spill.gdshader`; the noise only bends the middle of the fade, so it never starts or ends in a line). Two kinds
of the same surface drift into each other's colour (`_ease`).

**Fences.** `fences.gd` makes twenty styles of fence and eleven gates out of loose boards; `props.gd` lets a car smash any panel.
The card of a kerb is raised, so it shows from behind the car.

**Beside and under the road.** `flanks.gd` builds what a raised road stands on: masonry, sleepers, piling, rock or concrete, with
buttresses. Loose rocks are cut by planes (`Folds.hewn`) and heaps are gullied (`Folds.heap`). Mist lies along the land.

**People.** `folk.gd` folds everybody who is not in a stand; nobody is made of boxes any more. `crowd.gd` has the stands.

**Fire and smoke.** Every fire that burns all the time is `blaze.gd`; aeroplanes leave `smoke_trail.gd`, which hangs and fades.

**Photo mode** (`photo_mode.gd`) is on the pause page: free camera, looks, frames, and saving to the phone's gallery.

**What far things cost.** A bed of plants (one MultiMesh for each 40 m square and kind) is only drawn while something in it stands:
folded plants are drawn as nothing but still have to be worked out by the phone. Grass stops at 210 m and loose props at 240 m,
further than any view but a chase dipping under a bridge. The worst moment (City, after the metro bridge) went from 1,650,000
triangles to 660,000.

## The sky and the marketing video (since 0.22.1)

- **Sky** (`shaders/sky.gdshader`, `scripts/world/heavens.gd`): torn washes of paper, clouds cut from card with shadows, three
  ridges of far hills, stars at night. Seen only by views that can look up to the horizon: a chase dipping under a bridge, and photo
  mode. Its colours follow the level's light; a level may give its own with `"heaven"` ([high, low, land, cloud]), leave the hills
  out with `"open_sea"`, or do without a sky with `"indoors"`.
- **Dust and tyre smoke** are paler (`_airy` in `main.gd`): they came out nearly black at night, on snow and on the volcano.
- **Video** (`tools/promo/`): `film.gd` films a scene of `shots.gd` in the real game, picture by picture, with a camera of its own
  (`"own": true` keeps the player's camera and race screen); `labels.gd` draws the words in the title's lettering, `splash.gd` the
  title picture; `edit.py` cuts it all to the beat of the title music (118 a minute; past its end the tune goes on at its loop point, as in the
  game). 77 seconds. About an hour of filming for the whole of it on four cores; only new scenes need filming again. Slow motion is a scene with `"fps": 600` and a `pace` in tenths, so that every picture is a whole number of steps (at
  240 every fifth picture moved twice as far). The Google Play badge is Google's and is not kept here.

## World Tour (since 0.23.0)

The fifth cup, chosen by the owner; it opens after a top three in the fourth cup. Each place has a file of its own in
`scripts/world/places/`.

- **Venice Canals** (`venice`): jump over the Grand Canal with gondolas beneath, St Mark's Square with cafe tables and pigeons, a run
  of humpback bridges, a flooded street
- **Dusty Gulch** (`west`): a steam train beside the road and a jump over its line, through the saloon, gold mine tunnel, stampede and
  tumbleweeds
- **Safari Plains** (`safari`): river crossing with hippos, jump over the watering hole with elephants, running with the herd, through a
  giant baobab
- **Frozen Shelf** (`polar`): jumps between ice floes, glowing ice cave, a whale that leaps over the road, over the deck of a ship stuck
  in the ice
- **Pharaoh's Run** (`pyramid`): through a pyramid, jump past the Sphinx, sandstorm, rolling stone ball

A herd that runs beside the road is a `Drove`: it waits until a car is within about 34 m, matches its speed for a stretch, then stops.
Ten Meshy animals cost 300 credits. Ten tunes and the hoofbeats cost about 6,760 ElevenLabs credits; each tune was checked for singing
by splitting off the voice, and a hummed passage was taken out of the second Venice tune.

## Materials and models (since 0.24.0)

**Materials.** The sheet of pressed materials (`assets/textures/skins.png`, made by `tools/reliefs.py` from Subcraft's recipes) has twenty
cells in two sets of rows. `PaperKit` names them: card, planks, brick, tiles, stone, bark, rock, tin, and since 0.24.0 dressed blocks,
sandstone, granite, ice, plaster, canvas, thatch, gold relief and bone. A face says what it is made of in the alpha of its colour
(`shaders/skins.gdshaderinc`), so a new material costs no texture, no draw call and no time. Set `b.skin` before drawing, or give
`PaperKit.lin(colour, PaperKit.CANVAS)` for a single face. All 25 levels use them: plaster on the Greek houses, blocks on the jungle
temples and the chateau, canvas on tents and awnings.

- On anything that wears (a builder with `wear`), plain card shows plates and rivets: use plaster, granite or planks there.
- `Folds.gable` and `Folds.hip` make tiles unless told otherwise (their last argument), and give the walls back their own material.
- A place's `library()` comes last, so that its own stones take the place of the shared ones of the same name.

**Models from elsewhere.** `tools/statues.py` (Meshy) and `tools/marblix.py` (the owner's game Marblix) cut a model down to a few hundred to
2,500 flat facets; `tools/statues.gd` saves them in `assets/models/statues/`. Of 245 Marblix models 14 were better than what was there and are used;
the rest are marble-run parts, too fine to read from our cameras, or no better than our own.

## Turbine Hall and the Grand Final (since 0.25.0)

**The place** (`scripts/world/places/turbine.gd`), track 26, after Paper Rally's level of the same name: the brick hall, the tall
chimney and the corkscrew are kept, on a longer and wider lap of 1,662 m made for our jumps. An orange evening; `dusk_ends` in its
look stops the sun before night falls. The four moments the owner chose:

- **Between the turbines**: the road goes in at one end of the hall and out at the other, past six machines with turning blades,
  steam, sparks and lit gauges
- **Corkscrew**: up and round the chimney on trestles, and over its own road
- **Belt and roofs**: up a coal belt with arrows running along it (`shaders/belt.gdshader`), then a jump from roof to roof
- **Falling chimney**: on the last lap the old chimney beside the start straight tips over and lands as the player gets there, in a cloud
  of paper dust. It starts 112 m before the line, so it works with any number of laps and both ways round. `Place.laps` tells a place
  how long the race is.

**The Grand Final** is the last page of the track book and of the championship: one race on Turbine Hall. It opens once all five cups
have been won outright, against rivals of any strength (`Championship.won`). As a single race or a time trial the track is always open.
`Championship.CUPS` is the number of real cups; the final is the page after them.

## Water on the road, and animals (since 0.25.0)

**Water's edge.** `scripts/world/flood.gd` lays water over the road (the drowned street in Venice, the ford on the safari). A level gives its
height as `"tide"` in its look; `Track.awash` says where the road lies below it. The sheet is laid close over the ground for a little way
up the shore and `flood.gdshader` moves the edge about in bays and nicks, so it never crosses the road in a straight line. What it has just
left is damp and dark. On the beach the waves come and go: `Beach.level` is the same sum as in `surf.gdshader`, so the game knows
who is in the water at any moment, and the sand slopes gently away from the road there (`_shelf`).

**Spray.** `scripts/world/wake.gd`: two torn sheets of water from the front wheels (`fan.gdshader`), folded drops and fine spray, a trail of foam
(`wake.gdshader`) and a crown of drops where a car goes in. For every car, less of it on Medium and Low.

**Animals** have no collision, so none may stand or walk where a car can drive: neither the road nor the run-off and rough beside it.
`Herd` places only as many as there is room for and looks at the whole way before one sets off, not just at where it is going.
`Herd.still` keeps animals out of sight until they are given a place. Horses beside a wagon or a trough go through `_with_horses` in `west.gd`.
After adding animals to a level, drive a lap both ways and check that none comes within what a car can reach
(`Track.WIDTH / 2 + extra + soft` from the middle of the road).

## Small moving things (since 0.25.1)

- `scripts/world/western_train.gd` builds the train of Dusty Gulch and Red Canyon: engine No. 7 with spoked wheels, side rods and main rods that
  work, tender, two coaches with people at the windows, logs, a goods van and a caboose. About 48,000 triangles in all. `Railway` runs it.
- The cooling fans of the Scorpion and the Jackrabbit turn, faster on the throttle (`Car._fans`), and slowly on the car page.
- The regatta in Venice rows at 3 metres a second and no longer tries to keep up with the player. While the player is behind the town it goes back
  to the start straight.
- Marketing video: two shots of Turbine Hall (`t_turbine`, `t_chimney`).

### Coloured smoke, softer damage smoke, bending rails (since 0.25.2)

- `SmokeFan` (`scripts/world/smoke_fan.gd`): somebody in the crowd with a smoke canister. Two each on the Night Funfair (pink,
  turquoise), Thunder Stadium (orange, purple), Mud Bowl (green, violet) and Turbine Hall (blue, red). `Place.smoke_fans` puts them
  beside the road, never within reach of a car (clearance over 7 m). Burns 9 seconds, rests 4 to 9, always blows away from the road. It uses the
  aeroplanes' `SmokeTrail`, smaller. Keep it to a couple per level: it is background.
- Smoke from a damaged car is pale and thin (`main.gd`, `c.damage.smoking`), so the road can always be seen through it.
- `World.bends` says which barriers dent: Armco, and painted steel rails (Funfair, the Desk, Turbine Hall). Posts keep their foot in the ground.

### A body of its own for each concept car

- `scripts/car/concept_bodies.gd` gives the Apex, Halo, Aurelia, Relay and Wedge their own bodywork; `concept_coachwork.gd` keeps what they share
  (floor, arms, canopy, seats). Both files are the same as in Paper Rally: change them there and here together.
- `LAYOUT` in that file says where each one carries its lamps, exhaust and number. `Car.head_lamp`, `tail_lamp` and `pipe` take it from there, so
  the glow sits on the lamps. All other cars keep the places they had.
- In a race they are 8,800 to 12,500 triangles each; the Scorpion, the heaviest car before, is 12,100.

### Three designs of their own for the concept cars

- `scripts/car/concept_liveries.gd` (the same file as in Paper Rally) holds three designs for each concept car. The painted panels are cut along the
  lines of a design, so the colour bends, dents and shades with the car. `Paintwork.designed` does it for the shell, the bumpers and the distant copy.
- In the paint shop they stand where the other cars have the works' stripes (`Paintwork.choices`). The second and third come in their own colours
  until the player picks others (`PaintJob.design`). Any other pattern goes on a plain body, without the design.

## The detailed car (since 0.31.0)

The player's own car is built finer than the rivals', as in Paper Rally: on the car page, in the paint shop, in races, in photo mode and in
replays. Rivals, the ghost and parked cars stay as they are. "Detailed car" among the picture effects switches it off for races (Low does);
the car page and paint shop always show it.

- `CarFinish.dress` (`scripts/car/car_finish.gd`) takes a finished car from `CarModel`, so the shape, dents, loose parts, patterns and stickers
  are the same for every car. It gives each triangle a material (paint, black trim, metal, lamp glass, rubber) from its colour.
- **Worn paint** needs no picture per car. Paper Rally keeps 33 MB of them; here the distance of each corner to its triangle's folds is worked
  out from the mesh (`_folds`, kept for the last few cars), and `bodywork.gdshader` rubs the paint off there. What the paint shop lays on the car
  remembers which triangle it lies on (`Builder.laid_on`), so it wears together with the panel below.
- **Fittings** (`scripts/car/fittings.gd`, `assets/fittings`): vents, latches, coolers, sills, tow hook, exhaust, mud flaps, fan guards and wheel faces
  from Paper Rally's kit, one mesh on the body and one on each wheel, with `fittings.gdshader`.
  They are dented together with the body (`dent_job.gd`), and what sat on a bumper goes when the bumper does.
- The two shaders share `car_look.gdshaderinc` and are on their own, or `paper.gdshader` would grow too large for the phone.
- A dent used to show only on the light body drawn beyond 40 m, so the chase views and photo mode showed none. Now a dented rival keeps the
  light body, dents and all, close by as well.
- The concept cars get only the wheel faces of the kit: `concept_bodies.gd` gives each its own coolers and pipes. Their designs are cut into the paint, and
  each piece remembers its panel (`pieces_of`), so the wear runs across the cut.
- After changing how cars look, run `tools/car_thumbs.gd` again for the small pictures.

### Lamps, windows and trim as in Paper Rally 1.0.211 (since 0.32.0)

- `car_trim.gd`, `cabin.gd`, `lenses.gd` and `showcase.gd` come from Paper Rally: panel gaps, rivets, louvres, lettered plates, a rear wiper, the
  name on the bumper, a high brake lamp, a furnished cabin, fitted parts for the concept cars (`fittings.gd`, `CONCEPTS`).
- `Showcase.dress` adds ridged lamp glass over a foil bowl and a bulb, and cut-paper reflections in the windows. Only in the showroom, the paint
  shop and photo mode (`Car.show_glass`): too dear for a race with eight cars.
- `showroom.gdshader` gives the pictures of cars in the menus their full colour; the race is not touched by it.
- Every car in a race has a driver at the wheel (`CarModel.exterior_cabin`, since 0.32.1). The cabins were open to view, but empty.
- The night glow sits on the car's real lamps (two thirds up its nose and tail). The glowing boxes that used to stand in for lamps are gone.

## Damage (since 0.32.0)

Looks only: it never changes how a car drives. `car_damage.gd` keeps count for one car, `dent_job.gd` works the new shapes out on another
thread, `panel_cut.gd` cuts doors, bonnet and boot out of the shell and swings them.

- It builds up by zone. A first hard knock dents, scrapes and tears a little card. The next one springs the struck door open and leaves the
  bumper or the wing hanging. More opens bonnet and boot, lets the bumper drag and spark; it wears through after 14 s of driving or falls off at
  the next blow. The numbers are at the top of `car_damage.gd`.
- A knock from another car rubs its colour off on the paint (`scuff.gdshader`), a barrier leaves grey.
- Torn pieces of card belong to the shell and hang on to one of its corners, so they never float beside the car. At most 18 a car.
- An open door shows its card, arm rest and strap; the bonnet an engine, the boot a fuel cell. Concept cars have no doors or lids: they dent,
  scrape and lose parts.
- One car is worked out at a time, the player's first. **Two threads must not loop over the same `const` list:** Godot hands both the same scratch
  value. That skipped slots of a mesh now and then, and crashed. Static variables, dictionaries and `LIST[i]` are safe.
- `DentJob.close` waits for the thread when the game closes; without it the game ended in a crash.
