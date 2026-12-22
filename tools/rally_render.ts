// Renders the "Rally" car sounds into audio/rally with the live synthesiser of Trollvei 84.
//   git clone https://github.com/matthewthedude/rallybench  (then: npm install --ignore-scripts)
//   RALLYBENCH=/path/to/rallybench node tools/rally_render.ts audio/rally
import fs from 'node:fs';
const R = process.env.RALLYBENCH ?? '/home/user/matthewthedude/rallybench';
const { loadSound, PARTS } = await import(R + '/test/audio_render.ts');
const { newCar, newWeather } = await import(R + '/test/audio_film.ts');
const { Controls } = await import(R + '/src/audio/controls.ts');
const { BLOCK, SR } = await import(R + '/src/audio/dsp.ts');
const { Synth } = await import(R + '/src/audio/synth.ts');
const { OWN } = await import(R + '/src/audio/road.ts');

const out = process.argv[2];
const data = await loadSound(R + '/public/assets/audio/audio.pack');
const ownWas = { ...OWN };

// `drive(t, car, synth)` sets the car for time t; records `seconds` after `pre` seconds.
function render(solo: string[], pre: number, seconds: number, drive: (t: number, car: any, synth: any, events: any[]) => void, shots = false) {
  Object.assign(OWN, ownWas);
  const synth = new Synth(data);
  const G = synth.kit.g;
  for (const k in PARTS) if (!solo.includes(k)) for (const g of PARTS[k]) G[g] = 0;
  for (const k in OWN) OWN[k] = 0;
  if (!shots) synth.engine.shot = () => {};
  const C = new Controls(); C.volumes = [.8, 1, 1]; C.open = new Float32Array([1, 1]); C.openStep = 1e9;
  const car = newCar(), weather = newWeather(); weather.rain = 0; weather.fog = 0;
  const view = { mode: 'chase', distance: 5, pan: 0, relativeSpeed: 0 };
  const n = Math.ceil((pre + seconds) * SR / BLOCK) * BLOCK, mono = new Float32Array(n), l = new Float32Array(BLOCK), r = new Float32Array(BLOCK);
  let next = 0, frame = 0;
  for (let i = 0; i < n; i += BLOCK) {
    const now = i / SR;
    if (now >= next) {
      const t = frame / 60, events: any[] = [];
      drive(t - pre, car, synth, events);
      car.t = t; car.y += car.vy / 60; car.s = car.y;
      C.update(car, events, weather, view, 1 / 60); synth.post(C.row, C.events, t); C.events.length = 0; frame++; next = frame / 60;
    }
    synth.render(l, r);
    for (let j = 0; j < BLOCK; j++) mono[i + j] = (l[j] + r[j]) * .5;
  }
  return mono.subarray(Math.round(pre * SR));
}

function steady(rpm: number, throttle: number) {
  return (_t: number, car: any) => {
    car.rpm = rpm; car.throttle = throttle; car.boost = throttle ? Math.min(Math.max((rpm - 1800) / 2800, 0), 1) : 0;
    car.gear = 3; car.speed = car.vy = rpm / 8200 * 45;
  };
}

// A loop a whole number of engine cycles long, its end folded over its start.
function loop(x: Float32Array, rpm: number) {
  const cycle = 120 / rpm, len = Math.round(Math.round(1.6 / cycle) * cycle * SR), fade = Math.round(.15 * SR), y = x.slice(0, len);
  for (let i = 0; i < fade; i++) { const a = i / fade * Math.PI / 2; y[i] = x[i] * Math.sin(a) + x[len + i] * Math.cos(a); }
  return y;
}

function level(x: Float32Array, rms: number) {
  let s = 0; for (const v of x) s += v * v; const k = rms / Math.max(Math.sqrt(s / x.length), 1e-9);
  return x.map(v => Math.tanh(v * k / .95) * .95);
}

// One-offs start and end at silence, so they do not click.
function fades(x: Float32Array) {
  const a = Math.round(.004 * SR), b = Math.round(.12 * SR);
  for (let i = 0; i < a; i++) x[i] *= i / a;
  for (let i = 0; i < b; i++) x[x.length - 1 - i] *= i / b;
  return x;
}

function save(name: string, x: Float32Array) {
  const b = Buffer.alloc(44 + 2 * x.length);
  b.write('RIFF', 0); b.writeUInt32LE(36 + 2 * x.length, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(SR, 24); b.writeUInt32LE(2 * SR, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(2 * x.length, 40);
  let peak = 0, s = 0;
  for (let i = 0; i < x.length; i++) { b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x[i])) * 32767), 44 + 2 * i); peak = Math.max(peak, Math.abs(x[i])); s += x[i] * x[i]; }
  fs.writeFileSync(`${out}/${name}.wav`, b);
  console.log(name, (x.length / SR).toFixed(2), 's  peak', peak.toFixed(2), 'rms', (20 * Math.log10(Math.sqrt(s / x.length))).toFixed(1), 'dB');
}

const RPM = [1100, 2400, 4000, 5600, 7200];
RPM.forEach((rpm, i) => {
  save(`on_${i}`, level(loop(render(['engine', 'turbo', 'gears'], 2.5, 3, steady(rpm, 1)), rpm), .14 + .012 * i));
  save(`off_${i}`, level(loop(render(['engine', 'gears'], 2.5, 3, steady(rpm, 0)), rpm), .075 + .008 * i));
});

// Blow-off flutter: the throttle shuts against full boost.
save('flutter', fades(level(render(['turbo'], 2, .7, (t, car) => { steady(5600, t < 0 ? 1 : 0)(t, car); if (t >= 0) car.boost = Math.max(0, 1 - t * 5); if (t >= 0) car.gear = 3; }), .09)));

// Shots in the exhaust: everything but the bangs silenced.
[1.5, .8, 1.1].forEach((strength, i) => {
  let done = false;
  const x = render(['engine'], 1, .6, (t, car, synth) => {
    const G = synth.kit.g; G.collector = 0; G.intake = G.shake = G.clatter = G.gate = G.oIntake = G.oClatter = G.oGate = 0;
    steady(3000, 0)(t, car);
    if (t >= 0 && !done) { done = true; synth.engine.constructor.prototype.shot.call(synth.engine, strength); }
  });
  save(`pop_${i}`, fades(level(x, .09)));
});

// Tyres sliding.
save('skid', level(loop(render(['scrub'], 2, 3, (t, car) => { car.rpm = 3000; car.speed = car.vy = 20; car.gear = 3; for (const w of car.wheels) w.slipLat = 7; car.ay = 8; }), 3000), .12));
