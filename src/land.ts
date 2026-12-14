import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";

// Fixed scenery. Rebuilding the arena must not consume gameplay random numbers.
export function landscape(scene: THREE.Scene): void {
	let seed = 127;
	function rand() {
		seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
		return seed / 4294967296;
	}
	const tau = Math.PI * 2;
	const pieces: THREE.BufferGeometry[] = [];
	const rock = new THREE.DodecahedronGeometry(1);
	const slab = new THREE.BoxGeometry();
	const peak = new THREE.ConeGeometry(1, 1, 7);
	const taper = new THREE.CylinderGeometry(1, 0.38, 1, 9);
	const disc = new THREE.CylinderGeometry(1, 1, 1, 48);
	const point = new THREE.ConeGeometry(1, 1, 3);
	function put(
		shape: THREE.BufferGeometry,
		color: number,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		yaw = 0,
		tilt = 0,
	) {
		const geo = shape.index ? shape.toNonIndexed() : shape.clone();
		geo.scale(w, h, d).rotateZ(tilt).rotateY(yaw).translate(x, y, z);
		geo.deleteAttribute("uv");
		const rgb = new THREE.Color(color);
		const colors = new Float32Array(geo.getAttribute("position").count * 3);
		for (let i = 0; i < colors.length; i += 3) rgb.toArray(colors, i);
		geo.setAttribute("color", new THREE.BufferAttribute(colors, 3));
		pieces.push(geo);
	}
	function batch(shadow: boolean, lit = true) {
		const geometry = mergeGeometries(pieces);
		const material = lit
			? new THREE.MeshStandardMaterial({
					vertexColors: true,
					flatShading: true,
				})
			: new THREE.MeshBasicMaterial({ vertexColors: true });
		const mesh = new THREE.Mesh(geometry, material);
		mesh.castShadow = shadow;
		mesh.receiveShadow = lit;
		scene.add(mesh);
		for (const g of pieces) g.dispose();
		pieces.length = 0;
	}
	// Distant ridges, sea and high clouds.
	put(disc, 0x55c5cc, 0, -10, 0, 155, 1, 155);
	for (let i = 0; i < 48; i++) {
		const a = (i * tau) / 48;
		const radius = 66 + rand() * 36;
		const x = Math.cos(a) * radius,
			z = Math.sin(a) * radius;
		const h = 14 + rand() * 29,
			w = 10 + rand() * 13;
		put(peak, i % 2 ? 0x729ab5 : 0x608e9e, x, h / 2 - 12, z, w, h, w);
		if (h > 30)
			put(peak, 0xeaf9ff, x, h * 0.9 - 12, z, w * 0.204, h * 0.2, w * 0.204);
		if (i % 3 === 0) {
			const y = 19 + rand() * 18;
			for (let k = -2; k <= 2; k++)
				put(rock, 0xfff9e9, x + k * 4, y + rand(), z, 7, 1 + rand() * 3, 6);
		}
	}
	batch(false, true);

	const bark = 0x775044,
		leaf = [0x3c8263, 0x69a843, 0xb0cb4c, 0xe7ac41];
	function tree(x: number, y: number, z: number, s: number) {
		put(taper, bark, x, y + 1.6 * s, z, 0.26 * s, 3.2 * s, 0.26 * s, 0, 0.09);
		const c = leaf[Math.floor(rand() * leaf.length)] ?? 0x69a843;
		for (let i = 0; i < 4; i++) {
			const a = (i * tau) / 3;
			put(
				rock,
				i === 3 ? 0xb7d64d : c,
				x + Math.cos(a) * s,
				y + (i === 3 ? 4.7 : 3.3 + rand() * 0.7) * s,
				z + Math.sin(a) * s,
				2.1 * s,
				1.55 * s,
				1.9 * s,
				a,
			);
		}
	}
	function island(x: number, y: number, z: number, r: number) {
		put(taper, 0x625e68, x, y - r * 0.8, z, r, 1.6 * r, r);
		put(disc, 0x82bb51, x, y, z, r, 0.5, r);
		for (let i = 0; i < 9; i++) {
			const a = (i * tau) / 9;
			put(
				rock,
				0x777583,
				x + r * 0.7 * Math.cos(a),
				y - r * 0.85,
				z + r * 0.7 * Math.sin(a),
				r * 0.31,
				r * (0.3 + rand() * 0.7),
				r * 0.31,
				a,
			);
		}
	}
	for (const [x, y, z, r] of [
		[-26, 9, -38, 5],
		[16, 7, -46, 8],
		[34, 10, 12, 5],
		[-31, 5, 21, 6],
		[4, 12, 46, 8],
	] as const) {
		island(x, y, z, r);
		tree(x - r * 0.5, y, z, 1);
		for (let j = 0; j < 3; j++) {
			const h = (j === 1 ? 1.4 : 0.75) * r;
			const tx = x + (j - 1) * r * 0.34;
			put(slab, 0xe2d7b8, tx, y + h / 2, z, 2, h, 2);
			put(peak, 0x305b74, tx, y + h + 2, z, 1.7, 4, 1.7);
			put(slab, 0xffce68, tx, y + h - 1, z + 1.01, 0.35, 1.5, 0.1);
		}
	}
	batch(false);
	island(0, -0.25, 0, 20);
	// Low meadow patches and clumps leave the center clear.
	for (let i = 0; i < 330; i++) {
		const a = rand() * tau,
			r = 2 + Math.sqrt(rand()) * 17.6;
		const x = r * Math.cos(a),
			z = r * Math.sin(a);
		put(
			rock,
			i % 2 ? 0x90c455 : 0x70af4b,
			x,
			-0.036,
			z,
			1.2,
			0.045 + rand() * 0.022,
			0.8,
			a,
		);
		for (let k = 0; k < 4; k++) {
			const h = (0.12 + rand() * 0.33) * Math.min(1, r / 11);
			put(
				point,
				k % 2 ? 0x619c38 : 0xb0d950,
				x + rand() * 0.5,
				h * 0.4,
				z + rand() * 0.5,
				0.062,
				h,
				0.062,
				a,
				rand() - 0.5,
			);
		}
		if (i % 3 === 0)
			put(
				rock,
				[0xffffdf, 0xffc64b, 0xaea5fb][Math.floor(rand() * 3)] ?? 0xffffdf,
				x,
				0.22,
				z,
				0.112,
				0.085,
				0.112,
			);
	}
	batch(false);
	for (let i = 0; i < 29; i++) {
		const a = (i * tau) / 29,
			r = 18 + rand() * 1.5;
		const x = r * Math.cos(a),
			z = r * Math.sin(a);
		put(rock, 0x8c9382, x, 0.1, z, 1.3, 0.5 + rand(), 1.1, a);
		if (i % 3 === 0) tree(x, 0, z, 1 + rand() * 0.6);
	}
	// Paired ruined gates sit outside the walkable circle.
	for (const yaw of [-0.54, 1.32, 3.55]) {
		const anchor = (offset: number) =>
			[
				17.5 * Math.sin(yaw) + offset * Math.cos(yaw),
				-17.5 * Math.cos(yaw) + offset * Math.sin(yaw),
			] as const;
		for (const side of [-1, 1]) {
			const [x, z] = anchor(side * 2.7);
			for (let i = 0; i < 5; i++)
				put(
					slab,
					i % 2 ? 0xd4c4a0 : 0xc2b59b,
					x,
					0.5 + i,
					z,
					1.18,
					0.99,
					1.22,
					-yaw,
				);
			for (const y of [0.35, 4.78])
				put(slab, 0xdacbad, x, y, z, 1.63, 0.65, 1.65, -yaw);
		}
		for (let i = 0; i < 11; i++) {
			const a = ((i + 0.5) * Math.PI) / 11;
			const [x, z] = anchor(Math.cos(a) * 2.7);
			put(
				slab,
				i === 5 ? 0xffce68 : 0xd9cdae,
				x,
				5 + Math.sin(a) * 2.7,
				z,
				i === 5 ? 1.8 : 1.12,
				0.87,
				1.3,
				-yaw,
				a,
			);
		}
	}
	batch(true);
	for (const shape of [rock, slab, peak, taper, disc, point]) shape.dispose();
}
