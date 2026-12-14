export const radius = 7;
export const sites = [
	[0, 0],
	[-7, -6],
	[7, -6],
	[0, -12],
	[-10, 4],
	[10, 4],
];
export function move(
	x: number,
	z: number,
	dx: number,
	dz: number,
	step: number,
) {
	const length = Math.hypot(dx, dz) || 1;
	x += (dx / length) * step;
	z += (dz / length) * step;
	const scale = Math.max(1, Math.hypot(x, z) / 15);
	return [x / scale, z / scale];
}
export function strike(x: number, z: number, broken: Set<number>) {
	return sites.flatMap(([a, b], i) =>
		!broken.has(i) && Math.hypot(x - a, z - b) <= radius ? [i] : [],
	);
}
export function flight(t: number, height: number, lift: number) {
	return Math.max(0, height + lift * t - 12 * t * t);
}
