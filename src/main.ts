import * as T from "three";
import { landscape } from "./land";
import { flight, move, radius, sites, strike } from "./rules";

const scene = new T.Scene();
scene.background = new T.Color(0x86cef1);
scene.fog = new T.FogExp2(0xc3e6ee, 0.014);
const camera = new T.PerspectiveCamera(60, 1, 0.1, 350);
const renderer = new T.WebGLRenderer({ antialias: true });
document.body.append(renderer.domElement);
function resize() {
	camera.aspect = innerWidth / innerHeight;
	camera.updateProjectionMatrix();
	renderer.setPixelRatio(Math.min(devicePixelRatio, 1.5));
	renderer.setSize(innerWidth, innerHeight);
}
resize();
addEventListener("resize", resize);
const sun = new T.DirectionalLight(0xffefd0, 2.1);
sun.position.set(6, 10, 5);
scene.add(sun, new T.HemisphereLight(0xfffaff, 0xbdb9ad, 1.7));
landscape(scene);
const hero = new T.Group();
scene.add(hero);
const cube = new T.BoxGeometry();
function part(
	parent: T.Object3D,
	color: number,
	w: number,
	h: number,
	d: number,
	x: number,
	y: number,
	z: number,
	geometry: T.BufferGeometry = cube,
) {
	const m = new T.Mesh(
		geometry,
		new T.MeshStandardMaterial({ color, flatShading: true }),
	);
	m.scale.set(w, h, d);
	m.position.set(x, y, z);
	parent.add(m);
	return m;
}
const legs = [-1, 1].map((s) =>
	part(hero, 0x263344, 0.2, 0.62, 0.23, s * 0.15, 0.34, 0),
);
part(hero, 0x294769, 0.62, 0.72, 0.4, 0, 0.96, 0);
part(
	hero,
	0xb63227,
	0.85,
	1,
	0.46,
	0,
	0.86,
	0.24,
	new T.CylinderGeometry(0.36, 0.64, 1, 7),
).rotation.x = -0.24;
part(hero, 0xe9a947, 0.72, 0.14, 0.53, 0, 1.31, 0);
part(hero, 0x243b52, 0.38, 0.42, 0.4, 0, 1.56, 0);
part(
	hero,
	0x993126,
	0.32,
	0.32,
	0.32,
	0,
	1.67,
	0,
	new T.DodecahedronGeometry(),
);
for (const s of [-1, 1]) part(hero, 0xffb94a, 0.2, 0.42, 0.26, s * 0.41, 1, 0);
function shade(parent: T.Object3D, size: number) {
	const shadow = new T.Mesh(
		new T.CircleGeometry(size, 24),
		new T.MeshBasicMaterial({
			color: 0x183332,
			transparent: true,
			opacity: 0.32,
		}),
	);
	shadow.rotation.x = -Math.PI / 2;
	shadow.position.y = 0.045;
	parent.add(shadow);
	return shadow;
}
shade(hero, 0.56);
const pillars = sites.map(([x, z]) => {
	const group = new T.Group();
	scene.add(group);
	group.position.set(x, 0, z);
	const shadow = shade(group, 1.2);
	const blocks = Array.from({ length: 32 }, (_, i) => {
		const row = Math.floor(i / 4);
		const trim = row === 0 || row === 7;
		const w = trim ? 0.87 : 0.65;
		const mesh = part(
			group,
			trim ? 0xe8a535 : row % 2 ? 0xa38f75 : 0xccbaa0,
			w,
			0.46,
			w,
			((i % 2) - 0.5) * (w + 0.02),
			0.24 + row * 0.48,
			((Math.floor(i / 2) % 2) - 0.5) * (w + 0.02),
		);
		return {
			mesh,
			start: mesh.position.clone(),
			angle: i * 2.4,
			speed: 1 + (i % 5),
		};
	});
	const gem = part(
		group,
		0xffbb27,
		0.46,
		0.74,
		0.46,
		0,
		4.7,
		0,
		new T.OctahedronGeometry(),
	);
	gem.material.emissive.setHex(0xf58309);
	return { blocks, gem, shadow, time: 0 };
});
const ring = new T.Mesh(
	new T.RingGeometry(0.92, 1, 64),
	new T.MeshBasicMaterial({
		color: 0xffdf62,
		side: T.DoubleSide,
		transparent: true,
	}),
);
ring.rotation.x = -Math.PI / 2;
scene.add(ring);
let yaw = 0,
	dash = 0,
	cool = 0,
	pulse = 0,
	rewind = false,
	elapsed = 0;
const broken = new Set<number>();
const keys = new Set<string>();
let audio: AudioContext | undefined;
function tone(up: boolean) {
	audio ??= new AudioContext();
	const osc = audio.createOscillator(),
		gain = audio.createGain(),
		now = audio.currentTime;
	osc.frequency.value = up ? 150 : 230;
	osc.frequency.exponentialRampToValueAtTime(up ? 800 : 36, now + 0.25);
	gain.gain.setValueAtTime(0.24, now);
	gain.gain.exponentialRampToValueAtTime(0.001, now + 0.38);
	osc.connect(gain).connect(audio.destination);
	osc.start();
	osc.stop(now + 0.4);
}
function reset() {
	hero.position.set(0, 0, 6);
	broken.clear();
	for (const p of pillars) p.time = 0;
	yaw = dash = cool = pulse = 0;
	rewind = false;
}
reset();
function cast() {
	if (pulse > 0 || rewind) return;
	for (const i of strike(hero.position.x, hero.position.z, broken))
		broken.add(i);
	pulse = 0.42;
	ring.position.copy(hero.position);
	ring.position.y = 0.22;
	tone(false);
}
addEventListener("keydown", (e) => {
	keys.add(e.code);
	if (e.repeat) return;
	if (e.code === "KeyR") reset();
	if (e.code === "KeyF") cast();
	if (e.code === "KeyQ" && broken.size) {
		rewind = true;
		tone(true);
	}
	if (e.code === "Space" && cool <= 0) {
		dash = 0.16;
		cool = 0.68;
	}
});
addEventListener("keyup", (e) => keys.delete(e.code));
addEventListener("blur", () => keys.clear());
let drag = 0;
renderer.domElement.onpointerdown = (e) => {
	drag = 0;
	renderer.domElement.setPointerCapture(e.pointerId);
};
renderer.domElement.onpointermove = (e) => {
	if (e.buttons === 1) {
		yaw -= e.movementX * 0.006;
		drag += Math.abs(e.movementX) + Math.abs(e.movementY);
	}
};
renderer.domElement.onpointerup = (e) => {
	if (drag < 5 && e.button === 0) cast();
};
const count = document.querySelector("#count") as HTMLElement;
const hint = document.querySelector("#hint") as HTMLElement;
let previous = performance.now();
renderer.setAnimationLoop((now) => {
	const dt = Math.min(0.05, (now - previous) / 1000);
	previous = now;
	elapsed += dt;
	const key = (s: string) => Number(keys.has(`Key${s}`));
	const a = key("D") - key("A"),
		b = key("S") - key("W") || (!a && dash > 0 ? -1 : 0);
	const sin = Math.sin(yaw),
		cos = Math.cos(yaw);
	const dx = cos * a + sin * b,
		dz = cos * b - sin * a;
	const pos = hero.position;
	const [x, z] = move(pos.x, pos.z, dx, dz, dt * (dash > 0 ? 32 : 6));
	if (a || b) hero.rotation.y = Math.atan2(-dx, -dz);
	if (
		!sites.some(
			([sx, sz], i) => !broken.has(i) && Math.hypot(sx - x, sz - z) < 1.17,
		)
	)
		pos.set(x, 0, z);
	legs.forEach((leg, i) => {
		leg.rotation.x = a || b ? Math.sin(elapsed * 15 + i * Math.PI) * 0.52 : 0;
	});
	dash -= dt;
	cool -= dt;
	pulse = Math.max(0, pulse - dt);
	ring.visible = pulse > 0;
	ring.scale.setScalar(radius * (1 - pulse / 0.42));
	ring.material.opacity = pulse * 2;
	pillars.forEach((p, i) => {
		p.gem.rotation.y = elapsed;
		if (!broken.has(i) && !p.time) {
			p.gem.visible = p.shadow.visible = true;
			return;
		}
		p.time = broken.has(i)
			? T.MathUtils.clamp(p.time + dt * (rewind ? -1.6 : 1), 0, 1.65)
			: 0;
		const t = p.time;
		if (!t) broken.delete(i);
		p.gem.visible = p.shadow.visible = !t;
		for (const { mesh, start, angle, speed } of p.blocks) {
			const dist = speed * t * (1 - 0.28 * t);
			mesh.position.set(
				start.x + Math.sin(angle) * dist,
				0.24 + flight(t, start.y - 0.24, 4 + speed),
				start.z + Math.cos(angle) * dist,
			);
			mesh.rotation.set(t * speed, t * 3, t);
		}
	});
	if (!broken.size) rewind = false;
	if (
		sites.some(
			([sx, sz], i) =>
				!broken.has(i) && Math.hypot(sx - pos.x, sz - pos.z) < 1.17,
		)
	)
		pos.set(0, 0, 6);
	count.textContent = `${broken.size} / ${sites.length}`;
	hint.textContent = rewind
		? "Reweaving stone…"
		: broken.size === sites.length
			? "Sanctuary cleared · Q to rebuild"
			: strike(pos.x, pos.z, broken).length
				? "F   ·   Unleash Force"
				: "Move closer to a golden pillar";
	camera.position.set(
		pos.x + sin * 6,
		3.2 + pulse * 0.22 * Math.sin(now * 0.1),
		pos.z + cos * 6,
	);
	camera.lookAt(pos.x - sin * 2, 1.3, pos.z - cos * 2);
	renderer.render(scene, camera);
});
