import math
import random
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "game" / "audio"
OUT.mkdir(parents=True, exist_ok=True)


def write(name, samples):
    peak = max(abs(x) for x in samples) or 1
    scale = min(0.94 / peak, 1.0)
    pcm = bytearray()
    for value in samples:
        v = max(-1.0, min(1.0, value * scale))
        n = int(v * 32767)
        pcm.extend((n & 255, (n >> 8) & 255))
    with wave.open(str(OUT / name), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes(pcm)


def tone(t, hz, harmonics=3):
    return sum(math.sin(2 * math.pi * hz * k * t) / (k ** 1.7) for k in range(1, harmonics + 1))


def music():
    dur = 16.0
    # D sus/add9, slow pulsing sine pads and a sparse, soft pentatonic harp motif.
    notes = [146.832, 220.0, 293.665, 369.994, 440.0]
    plucks = [(0.8, 587.33), (3.4, 440.0), (6.1, 369.99), (9.6, 293.66), (12.7, 440.0), (15.1, 587.33)]
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        phase = t / dur * 2 * math.pi
        # All bed modulation completes integer cycles; endpoints meet cleanly.
        pad = 0.0
        for j, hz in enumerate(notes[:4]):
            wobble = 0.86 + 0.14 * math.sin(phase + j * 0.8)
            pad += wobble * (tone(t, hz, 2) * 0.72 + math.sin(2 * math.pi * hz * 2.003 * t) * 0.24)
        pad *= 0.115
        harp = 0.0
        for start, hz in plucks:
            # Circular time distance lets notes ring over the loop boundary.
            age = (t - start) % dur
            if age < 1.7:
                env = math.exp(-age * 2.7) * (1 - math.exp(-age * 35))
                harp += env * (math.sin(2 * math.pi * hz * age) + .28 * math.sin(2 * math.pi * hz * 2.01 * age)) * .055
        out.append(pad + harp)
    # Crossfade the final 100 ms back into the opening so the exported loop
    # has a quiet, continuous wrap even though the pad voicings are detuned.
    fade = int(RATE * 0.1)
    head = out[:fade]
    for j in range(fade):
        x = j / (fade - 1)
        source = out[n - fade + j]
        target = head[fade - 1 - j]
        out[n - fade + j] = source * (1 - x) + target * x
    write("music.wav", out)


def effect(name, duration, fn):
    write(name, [fn(i / RATE) for i in range(int(duration * RATE))])

music()
rng = random.Random(12)
# Soft crystalline upward sweep with a quick chime bloom.
effect("cast.wav", 1.15, lambda t: (0.32 * math.exp(-t * 3.2) * math.sin(2*math.pi*(510*t + 640*t*t)) + 0.20*math.exp(-t*5)*math.sin(2*math.pi*1046*t) + (rng.random()-.5)*0.018*math.exp(-t*12)))
# Rounded low thump under a bright, short magical glint.
effect("impact.wav", 0.9, lambda t: (0.55*math.exp(-t*6)*math.sin(2*math.pi*(92*t-22*t*t)) + 0.20*math.exp(-t*9)*math.sin(2*math.pi*740*t) + (rng.random()-.5)*0.025*math.exp(-t*17)))
# Warm restorative shimmer, gentle two-note rise and falling sparkle.
effect("restore.wav", 1.7, lambda t: (0.26*math.exp(-t*2.0)*math.sin(2*math.pi*523.25*t) + 0.23*math.exp(-max(0,t-.17)*2.5)*(t>.17)*math.sin(2*math.pi*659.25*(t-.17)) + 0.13*math.exp(-max(0,t-.36)*3)*(t>.36)*math.sin(2*math.pi*1046.5*(t-.36)) + (rng.random()-.5)*0.009*math.exp(-t*4)))
