"""Synthesize a short, layered taxi dispatch trill without recorded samples."""
import math
import struct
import wave
from pathlib import Path

root = Path(__file__).resolve().parents[1]
rate = 44100
# Low pluck, two octaves of bells, bright tine. Pitch class G sharp.
voices = [(415.3, .015, .032), (830.6, .008, .073),
          (1661.2, .006, .083), (3322.4, .005, .092)]
pattern = [
    (.31, .14, .02, 0), (0, .22, .08, .17), (0, .17, .09, .14),
    (0, .22, .24, .02), (0, .17, .01, 0), (0, .23, .29, .01),
    (.34, .01, .02, 0), (.32, .26, .03, 0), (.45, .05, .01, .14),
    (0, .26, .24, .01), (0, 0, .14, .01),
]

def strike(t, voice, level, index):
    freq, attack, decay = voices[voice]
    if voice == 1 and index in (1, 3, 5, 9):
        decay = .038
    if voice == 2 and index in (1, 2):
        decay = .018
    # Short hammer attack followed by a ringing partial and a soft overtone.
    envelope = math.sin(min(t / attack, 1) * math.pi / 2)
    envelope *= math.exp(-max(t - attack, 0) / decay)
    phase = math.tau * freq * t + voice * 1.3
    ring = math.sin(phase) + .11 * math.sin(phase * 1.003)
    click = .25 * math.sin(phase * 3.02) * math.exp(-t * 160)
    return level * envelope * (ring + click)

samples = [0.] * round(rate * 1.52)
for index, levels in enumerate(pattern):
    first = round(rate * (.145 + .125 * index))
    for j in range(round(.125 * rate)):
        t = j / rate
        tail = min(1., (.125 - t) / .012)
        if index == len(pattern) - 1:
            tail *= math.exp(-max(0, t - .008) * 55)
        samples[first+j] = tail * sum(strike(t, v, level, index)
                                     for v, level in enumerate(levels) if level)

gain = min(.118 / math.sqrt(sum(s*s for s in samples) / len(samples)),
           .88 / max(map(abs, samples)))
data = b"".join(struct.pack("<h", round(s * gain * 32767)) for s in samples)
for dest in ["scripts/media/yandaxi/order.wav", "docs/order.wav"]:
    with wave.open(str(root / dest), "wb") as stream:
        stream.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        stream.writeframes(data)
