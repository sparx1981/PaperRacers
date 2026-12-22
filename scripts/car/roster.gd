class_name Roster
extends RefCounted
## The car list, copied from Paper Rally (scripts/data/catalog.gd).

static var _cars: Array = []


static func cars() -> Array:
	if _cars.is_empty():
		var C := func(id, name, cls, style, drive, body, acc, stripe, top, accel, grip, steer, offroad, desc):
			return {"id": id, "name": name, "class": cls, "style": style, "drive": drive, "body": Color(body), "accent": Color(acc),
				"front_split": {"quattro":0.50,"t16":0.40,"rally1":0.46}.get(style,0.48),
				"differential_bias": 1.0 if style in ["classic","mini","estate"] else (2.6 if drive=="awd" else 1.8),
				"stripe": Color(stripe), "top": top, "accel": accel, "grip": grip, "steer": steer, "offroad": offroad, "desc": desc}
		_cars = [
			C.call("ventura", "Ventura 60", "1960s Classic", "classic", "rwd", "#6f9bb0", "#efe3c8", "#c8553d", 0.8, 0.78, 0.9, 1.05, 0.2, "A rounded sixties sports coupe. Light, lively and tail-happy."),
			C.call("pip", "Pip 1300", "1960s Mini", "mini", "fwd", "#c8553d", "#efe3c8", "#efe3c8", 0.82, 0.86, 1.02, 1.22, 0.2, "A tiny front-drive box with a contrast roof and four spot lamps. Darts through hairpins."),
			C.call("comet", "Comet 1600", "1970s Group 2", "escort", "rwd", "#efe3c8", "#3f6fa8", "#c8553d", 0.88, 0.88, 0.95, 1.06, 0.3, "Boxy two-door rear-drive saloon on flared arches. Slides for days."),
			C.call("stiletto", "Stiletto HF", "1970s Group 4", "stratos", "rwd", "#2f8a8a", "#e8c05a", "#efe3c8", 0.96, 1.0, 0.95, 1.12, 0.2, "Short mid-engined wedge with a wraparound screen. Twitchy and thrilling."),
			C.call("strega", "Strega B", "1980s Group B", "groupb_rwd", "rwd", "#efe3c8", "#3f6fa8", "#c8553d", 1.04, 1.06, 0.92, 1.0, 0.25, "Long, low mid-engined Group B. Brutal power to the rear wheels."),
			C.call("tempest", "Tempest S1", "1980s Group B", "quattro", "awd", "#efe3c8", "#c8553d", "#e8b04a", 1.08, 1.15, 0.97, 0.94, 0.3, "Boxy four-wheel-drive turbo coupe with a towering wing. The sound of the eighties."),
			C.call("lince", "Lince T16", "1980s Group B", "t16", "awd", "#efe3c8", "#3f6fa8", "#c8553d", 1.04, 1.12, 1.0, 1.08, 0.3, "Stubby mid-engined hatch with bulging arches. Agile and explosive."),
			C.call("wraith", "Wraith S", "Group S Prototype", "groups", "awd", "#2f3a4a", "#e2763a", "#efe3c8", 1.12, 1.12, 1.0, 1.0, 0.2, "The prototype class that never raced. Low, light and savage."),
			C.call("quadra", "Quadra Evo", "1990s Group A", "integrale", "awd", "#c8553d", "#efe3c8", "#3f6fa8", 1.0, 1.04, 1.02, 1.0, 0.35, "Square five-door hatch with box arches and a roof spoiler. A legend of the era."),
			C.call("halcyon", "Halcyon GT4", "1990s Group A", "gt4", "awd", "#efe3c8", "#c8553d", "#2b2b2b", 1.04, 1.0, 0.98, 0.98, 0.3, "Sleek four-wheel-drive turbo coupe with a fastback and boot spoiler."),
			C.call("nimbus", "Nimbus Turbo", "1990s WRC", "impreza", "awd", "#2f4f9a", "#e8c05a", "#e8c05a", 1.06, 1.06, 1.04, 1.02, 0.35, "Compact four-door with a bonnet scoop, tall wing and gold wheels. Boxer burble included."),
			C.call("marten", "Marten RS", "2000s Group N", "evo", "awd", "#ece4d2", "#2f8a8a", "#c8553d", 1.02, 1.04, 1.02, 1.0, 0.35, "Turbo saloon with a scoop and a big wing. Balanced on every surface."),
			C.call("lynx", "Lynx Turbo", "2000s WRC", "wrc", "awd", "#35302c", "#e2763a", "#e8c05a", 1.08, 1.08, 1.04, 1.0, 0.35, "A noughties world rally hatch. Huge grip, fierce turbo."),
			C.call("fennec", "Fennec R2", "Modern Rally2", "rally2", "awd", "#f0f0ea", "#d9a441", "#2f8a8a", 1.02, 1.02, 1.05, 1.08, 0.35, "A modern privateer's weapon. Precise and easy to trust."),
			C.call("vortex", "Vortex R1", "Modern Rally1", "rally1", "awd", "#c8553d", "#2b2b2b", "#efe3c8", 1.14, 1.15, 1.08, 1.03, 0.35, "Top-class hybrid hatch with wild aero. The fastest car here."),
			C.call("otter", "Otter Estate", "Fun / Estate", "estate", "fwd", "#d9a441", "#7a3b3b", "#efe3c8", 0.92, 0.92, 1.04, 1.02, 0.4, "A family estate with a rally heart. Very stable."),
			C.call("badger", "Badger 4x4", "Off-road 4x4", "suv", "awd", "#5f7f4a", "#e08a3a", "#2f3a2a", 0.9, 0.86, 1.1, 0.9, 0.9, "Heavy cross-country 4x4. Ignores rough ground."),
			C.call("mule", "Mule Trophy", "Off-road Truck", "truck", "awd", "#e8b04a", "#2b2b2b", "#c8553d", 0.96, 0.9, 1.0, 0.88, 1.0, "Long-travel desert trophy truck. Flies over anything."),
			C.call("sandhopper", "Sandhopper", "Dune Buggy", "buggy", "rwd", "#e2763a", "#2b2b2b", "#e8c05a", 0.9, 1.1, 1.0, 1.15, 0.95, "Open tube-frame dune buggy. Tiny, twitchy and unstoppable off-road."),
			# Added from the reference audit: look-alikes with made-up names and liveries.
			C.call("scarab", "Scarab 1300", "1960s Rear-engine", "beetle", "rwd", "#3a9a86", "#efe3c8", "#c8553d", 0.8, 0.8, 0.94, 1.1, 0.3, "A round little rear-engined bug with a ducktail lid. Light at the front, so steer with the throttle."),
			C.call("alder", "Alder 328", "1990s Touring", "e36", "rwd", "#e8a33a", "#efe3c8", "#2b2b2b", 0.98, 1.0, 1.0, 1.04, 0.25, "A crisp touring coupe with quad lamps. Neutral until you ask too much of the rear."),
			C.call("gazelle", "Gazelle GT", "1970s Touring", "capri", "rwd", "#d6e03a", "#2b2b2b", "#efe3c8", 0.94, 0.96, 0.95, 1.02, 0.25, "A long-nosed fastback with flared arches and a ducktail. Loud, quick and a handful."),
			C.call("cormorant", "Cormorant RS", "1980s Group A", "cossie", "rwd", "#efe3c8", "#3f6fa8", "#c8553d", 1.0, 1.02, 0.98, 1.0, 0.3, "A big-winged hatch-saloon with a wide stance. Rear-drive, boosted and enthusiastic."),
			C.call("summit", "Summit Special", "Hill-climb Special", "pikes", "awd", "#c8302d", "#efe3c8", "#e8b04a", 1.12, 1.16, 1.06, 0.98, 0.15, "A low, wide silhouette racer with a splitter and a wing the size of a door. Built for one fast run."),
			C.call("verbena", "Verbena A100", "1970s Group 4", "berlinette", "rwd", "#2d5fc8", "#efe3c8", "#e8b04a", 0.92, 0.96, 0.98, 1.14, 0.3, "A rear-engined berlinette with a swooping fastback. Tiny, light and made for twisty gravel."),
			C.call("gallo", "Gallo V6", "1980s Group A", "gtv6", "rwd", "#efe3c8", "#2b4a8a", "#e8b04a", 0.98, 1.0, 0.98, 1.02, 0.25, "A hatchback coupe with a gruff V6 and a notchy gearbox."),
			C.call("mirage", "Mirage M", "1970s Group 5", "m1", "rwd", "#e8c040", "#c8302d", "#2b2b2b", 1.04, 1.04, 0.96, 1.0, 0.2, "A low wedge with pop-up lamps and a ducktail. Mid-engined and utterly committed."),
			C.call("rook", "Rook Turbo", "1980s Group B", "r5", "rwd", "#c8302d", "#efe3c8", "#2b2b2b", 1.06, 1.08, 0.95, 1.1, 0.25, "A boxy little hatch with the engine behind the seats and arches like a bodybuilder."),
			C.call("marmot", "Marmot 6R", "1980s Group B", "sixr4", "awd", "#e83a2d", "#efe3c8", "#2b3a8a", 1.04, 1.1, 1.0, 1.1, 0.3, "A stubby four-wheel-drive brick with a big rear wing and a thumping V6."),
			C.call("celeste", "Celeste GT-4", "1990s Group A", "celica", "awd", "#efe3c8", "#2f8a3a", "#c8302d", 1.02, 1.04, 1.02, 1.0, 0.35, "A sleek four-wheel-drive coupe-hatch with a bonnet scoop and a tall wing."),
			C.call("drover", "Drover 60", "Off-road 4x4", "patrol", "awd", "#3a3a3d", "#d9a441", "#c8553d", 0.88, 0.84, 1.1, 0.88, 0.9, "A tall expedition wagon on big tyres. Slow to turn, impossible to stop."),
		]
		for c in _cars:
			c["gold_wheels"] = c["id"] == "nimbus"
	return _cars


## How a car drives. Paper Rally's figures, pulled closer together so every car can race and clear the
## jumps. The Comet drives exactly as the car in earlier versions did.
static func handling(id: String) -> Dictionary:
	var car: Dictionary = by_id(id).duplicate()
	car["top"] = 0.95 + (float(car.top) - 0.88) * 0.3
	car["accel"] = 0.88 + (float(car.accel) - 0.88) * 0.6
	car["grip"] = 0.95 + (float(car.grip) - 0.95) * 0.7
	car["steer"] = 1.06 + (float(car.steer) - 1.06) * 0.5
	return car


static func by_id(id: String) -> Dictionary:
	for c: Dictionary in cars():
		if c.id == id:
			return c
	return cars()[2]
