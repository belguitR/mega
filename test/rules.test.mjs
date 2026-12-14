import assert from "node:assert/strict";
import test from "node:test";
import { flight, move, strike } from "../src/rules.ts";

test("diagonal movement and arena boundary", () => {
	assert.equal(Math.round(Math.hypot(...move(0, 0, 1, 1, 5))), 5);
	assert.deepEqual(move(15, 0, 1, 0, 4), [15, 0]);
	assert.deepEqual(move(2, 1, 0, 0, 5), [2, 1]);
});
test("range includes edge and ignores shattered pillars", () => {
	assert.deepEqual(strike(0, 7, new Set()), [0]);
	assert.deepEqual(strike(0, 7.01, new Set()), []);
	assert.deepEqual(strike(0, 7, new Set([0])), []);
	assert.deepEqual(strike(0, -6, new Set()), [0, 1, 2, 3]);
});
test("fragments rise, settle and return to origin at zero time", () => {
	assert.ok(flight(0.2, 2, 5) > 2);
	assert.equal(flight(2, 2, 5), 0);
	assert.equal(flight(0, 2, 5), 2);
});
