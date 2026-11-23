#!/usr/bin/env python3
"""Synthesises the board's sound sets (EG-801).

Writes assets/sounds/<set>/{move,capture,check,end,tick}.wav for every set
made here — `wood` and `minimal`. The `classic` set is the original files
and is not generated.

Everything is made in-house from noise, filters and damped sines, so there is
no third-party audio and no licence to track. Standard library only, and the
noise comes from a seeded generator, so a rerun writes the same bytes:

    python3 -I tool/gen_sounds.py

Every file is 44.1 kHz, 16-bit mono, starts on a short raised-cosine attack
and ends on a fade (no click at either end), and is peak-normalised to the
peak the classic file of the same sound has, so switching sets does not
change how loud the board is.
"""

import math
import os
import random
import struct
import wave

RATE = 44100

# The classic files' peaks: 27851 for every sound but the tick, which is
# quieter. Normalising to them keeps every set as loud as the original.
PEAK = 27851 / 32767
TICK_PEAK = 16528 / 32767

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT = os.path.join(ROOT, 'assets', 'sounds')


def samples(seconds):
    return int(round(seconds * RATE))


def silence(seconds):
    return [0.0] * samples(seconds)


def noise(rng, seconds):
    return [rng.uniform(-1.0, 1.0) for _ in range(samples(seconds))]


def envelope(signal, decay):
    """An exponential decay with time constant [decay] seconds."""
    return [x * math.exp(-i / (decay * RATE)) for i, x in enumerate(signal)]


def biquad(signal, kind, freq, q):
    """An RBJ-cookbook band-pass or low-pass filter."""
    w0 = 2 * math.pi * freq / RATE
    alpha = math.sin(w0) / (2 * q)
    cos = math.cos(w0)

    if kind == 'band':
        b0, b1, b2 = alpha, 0.0, -alpha
    else:
        b0 = (1 - cos) / 2
        b1 = 1 - cos
        b2 = (1 - cos) / 2

    a0, a1, a2 = 1 + alpha, -2 * cos, 1 - alpha
    b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0

    out = []
    x1 = x2 = y1 = y2 = 0.0

    for x in signal:
        y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, x
        y2, y1 = y1, y
        out.append(y)

    return out


def partial(freq, seconds, decay, amp=1.0, phase=0.0):
    """One damped sine."""
    return [
        amp
        * math.sin(2 * math.pi * freq * i / RATE + phase)
        * math.exp(-i / (decay * RATE))
        for i in range(samples(seconds))
    ]


def mix(*signals):
    length = max(len(s) for s in signals)

    return [
        sum(s[i] for s in signals if i < len(s)) for i in range(length)
    ]


def scale(signal, gain):
    return [x * gain for x in signal]


def delay(signal, seconds):
    return silence(seconds) + signal


def fit(signal, seconds):
    """Cut or pad [signal] to exactly [seconds]."""
    n = samples(seconds)

    return (signal + [0.0] * n)[:n]


def shape(signal, attack, release):
    """Raised-cosine fade in and out, so neither end clicks."""
    out = list(signal)
    a = max(1, samples(attack))
    r = max(1, samples(release))

    for i in range(min(a, len(out))):
        out[i] *= 0.5 - 0.5 * math.cos(math.pi * i / a)

    for i in range(min(r, len(out))):
        out[-1 - i] *= 0.5 - 0.5 * math.cos(math.pi * i / r)

    return out


def normalise(signal, peak):
    top = max(abs(x) for x in signal)

    return [x * peak / top for x in signal]


def write(set_name, sound, signal, peak=PEAK):
    folder = os.path.join(OUT, set_name)
    os.makedirs(folder, exist_ok=True)

    pcm = [
        max(-32767, min(32767, int(round(x * 32767))))
        for x in normalise(signal, peak)
    ]

    with wave.open(os.path.join(folder, sound + '.wav'), 'wb') as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(struct.pack('<%dh' % len(pcm), *pcm))


# --- wood -------------------------------------------------------------------


def knock(rng, seconds, centre, body, brightness=1.0):
    """A piece on a wooden board: a short band-passed noise burst for the
    contact and a few damped low partials for the board's body."""
    contact = envelope(noise(rng, seconds), 0.006)
    contact = biquad(contact, 'band', centre * brightness, 1.1)
    resonance = mix(
        partial(body, seconds, 0.045, 1.0),
        partial(body * 2.31, seconds, 0.022, 0.55),
        partial(body * 5.12, seconds, 0.010, 0.25 * brightness),
    )

    return mix(scale(contact, 2.2), scale(resonance, 0.6))


def mallet(freq, seconds, decay):
    """A soft marimba-like note: the fundamental and a faint fourth partial."""
    return mix(
        partial(freq, seconds, decay, 1.0),
        partial(freq * 3.93, seconds, decay / 4, 0.18),
    )


def wood(rng):
    write('wood', 'move', shape(fit(knock(rng, 0.16, 900, 190), 0.16),
                                0.001, 0.03))

    first = scale(knock(rng, 0.22, 1000, 200, 1.2), 0.7)
    second = delay(knock(rng, 0.16, 1000, 230, 1.6), 0.05)
    write('wood', 'capture', shape(fit(mix(first, second), 0.22),
                                   0.001, 0.03))

    tones = mix(
        scale(knock(rng, 0.08, 1100, 210), 0.35),
        shape(mallet(660, 0.24, 0.06), 0.004, 0.02),
        delay(shape(mallet(880, 0.17, 0.05), 0.004, 0.02), 0.075),
    )
    write('wood', 'check', shape(fit(tones, 0.24), 0.001, 0.03))

    chime = mix(
        partial(523.25, 0.55, 0.22, 1.0),
        partial(784.0, 0.55, 0.16, 0.45, 0.3),
        partial(1046.5, 0.55, 0.10, 0.25, 0.7),
        partial(1430.0, 0.55, 0.05, 0.10, 1.1),
    )
    write('wood', 'end', shape(fit(chime, 0.55), 0.004, 0.12))

    write('wood', 'tick', shape(fit(knock(rng, 0.05, 1800, 420), 0.05),
                                0.001, 0.012), TICK_PEAK)


# --- minimal ----------------------------------------------------------------


def tap(rng, seconds, tone):
    """A muted tap: low-passed noise barely there, under one soft partial."""
    contact = biquad(envelope(noise(rng, seconds), 0.003), 'low', 1200, 0.7)

    return mix(scale(contact, 0.8), partial(tone, seconds, 0.018, 0.9))


def minimal(rng):
    write('minimal', 'move', shape(fit(tap(rng, 0.09, 320), 0.09),
                                   0.002, 0.025))

    pair = mix(
        scale(tap(rng, 0.12, 300), 0.75),
        delay(tap(rng, 0.08, 380), 0.04),
    )
    write('minimal', 'capture', shape(fit(pair, 0.12), 0.002, 0.03))

    blips = mix(
        shape(partial(520, 0.09, 0.04), 0.008, 0.02),
        delay(shape(partial(620, 0.09, 0.04), 0.008, 0.02), 0.08),
    )
    write('minimal', 'check', shape(fit(blips, 0.18), 0.002, 0.03))

    fall = mix(
        shape(partial(523.25, 0.40, 0.12), 0.01, 0.05),
        delay(shape(partial(392.0, 0.28, 0.12), 0.01, 0.08), 0.12),
    )
    write('minimal', 'end', shape(fit(fall, 0.40), 0.01, 0.1))

    write('minimal', 'tick', shape(fit(partial(1000, 0.035, 0.008), 0.035),
                                   0.001, 0.01), TICK_PEAK)


if __name__ == '__main__':
    wood(random.Random(801))
    minimal(random.Random(802))
