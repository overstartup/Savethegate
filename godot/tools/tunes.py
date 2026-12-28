"""Our own sounds, made from numbers only (no samples, no licences): python tools/tunes.py assets/sfx
triumph: brass call, choir "aah", bells, drums. ding_1..3: the stars. gift: a present falls. firework: whistle-free soft bang."""
import sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100; rng = np.random.default_rng(4)
def hz(midi): return 440 * 2 ** ((midi - 69) / 12)
def env(n, up, down): t = np.arange(n) / SR; return np.clip(t / up, 0, 1) * np.clip((n / SR - t) / down, 0, 1)
def band(x, lo, hi): return sosfilt(butter(2, [lo, hi], 'band', fs=SR, output='sos'), x)


def saw(f, n, wobble=0.0, rate=5.2, tops=40):
    """Band-limited saw; f in Hz, vibrato grows in after a moment."""
    t = np.arange(n) / SR; bend = 1 + wobble * np.sin(2 * np.pi * rate * t + rng.uniform(0, 6)) * np.clip(t * 2.5, 0, 1); ph = 2 * np.pi * np.cumsum(f * bend) / SR + rng.uniform(0, 6)
    return sum(np.sin(k * ph) / k for k in range(1, min(tops, int(15000 / f)) + 1))


def brass(midi, long, loud=1.0):
    n = int((long + 0.18) * SR); out = np.zeros(n); t = np.arange(n) / SR
    for cents in (-6, 0, 7): # brighter while it swells, like a real horn
        f = hz(midi + cents / 100); ph = 2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 5.4 * t) * np.clip(t * 2 - 0.4, 0, 1) - 0.02 * np.exp(-t * 60))) / SR
        glow = np.clip(t / 0.045, 0, 1) * (0.75 + 0.25 * np.exp(-t * 5)); out += sum(np.sin(k * ph) * glow ** (k * 0.55) / k ** 0.85 * np.exp(-k * f / 5200) for k in range(1, 22))
    return out * env(n, 0.02, 0.16) * loud / 3


def choir(midi, long, loud=1.0, singers=5):
    """Many voices sing "aah": saws through the resonances of an open mouth."""
    n = int(long * SR); out = np.zeros((n, 2))
    for i in range(singers):
        x = saw(hz(midi + rng.normal(0, 0.07)), n, 0.006, rng.uniform(4.8, 6.0)) + rng.normal(0, 0.05, n); v = np.zeros(n)
        for f, w, g in ((760, 90, 1.0), (1180, 110, 0.6), (2850, 160, 0.28), (3700, 220, 0.16)):
            r = np.exp(-np.pi * w / SR); a = [1, -2 * r * np.cos(2 * np.pi * f * rng.uniform(0.96, 1.05) / SR), r * r]; y = lfilter([1 - r], a, x); v += g * y / (np.abs(y).max() + 1e-9)
        pan = rng.uniform(0.15, 0.85); out += (v * env(n, 0.22, 0.7))[:, None] * [np.cos(pan * np.pi / 2), np.sin(pan * np.pi / 2)]
    return out * loud / singers


def bell(midi, long=1.8, loud=1.0):
    n = int(long * SR); t = np.arange(n) / SR; f = hz(midi); return loud * env(n, 0.002, 0.05) * sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d) for m, a, d in ((1, 1, 2.6), (2.76, 0.45, 5), (5.4, 0.22, 9), (8.9, 0.08, 16)))
def drum(f=66, loud=1.0, long=1.1): n = int(long * SR); t = np.arange(n) / SR; return loud * (np.sin(2 * np.pi * (f * t + 5 * (1 - np.exp(-t * 26)) / 26 * 9)) * np.exp(-t * 4.2) + 0.25 * band(rng.normal(0, 1, n), 80, 900) * np.exp(-t * 40)) * env(n, 0.002, 0.05)
def cymbal(long=2.6, loud=1.0): n = int(long * SR); t = np.arange(n) / SR; return loud * band(rng.normal(0, 1, n), 4200, 15000) * np.exp(-t * 1.9) * env(n, 0.002, 0.1)
def swell(long, loud=1.0): n = int(long * SR); t = np.arange(n) / n; return loud * band(rng.normal(0, 1, n), 3500, 13000) * t ** 3


def mix(long, parts, hall=1.7, wet=0.22):
    """parts: (second, sound, pan 0..1)"""
    out = np.zeros((int(long * SR), 2))
    for at, x, pan in parts:
        i = int(at * SR); x = x if x.ndim == 2 else x[:, None] * [np.cos(pan * np.pi / 2), np.sin(pan * np.pi / 2)]; m = min(len(x), len(out) - i); out[i:i + m] += x[:m]
    n = int(hall * SR); room = np.stack([band(rng.normal(0, 1, n), 250, 7000) for _ in (0, 1)], 1) * np.exp(-np.arange(n) / SR * 4.2 / hall)[:, None]; room /= np.sqrt((room ** 2).sum(0))
    out += wet * np.stack([fftconvolve(out[:, c], room[:, c])[:len(out)] for c in (0, 1)], 1); out *= env(len(out), 0.001, 0.4)[:, None]
    return np.tanh(out / np.abs(out).max() * 1.25) * 0.9 / np.tanh(1.25)


def triumph():
    P = []; hit = 1.12
    for at, m, long in ((0.0, 67, 0.12), (0.15, 72, 0.12), (0.30, 76, 0.12), (0.45, 79, 0.44), (0.95, 76, 0.12), (hit, 84, 1.05), (2.25, 81, 0.22), (2.5, 83, 0.22), (2.75, 84, 1.7)):
        P += [(at, brass(m, long, 0.55), 0.42), (at, brass(m - 12, long, 0.35), 0.6)]
    for at, chord, long in ((0.45, (48, 60, 64, 67), 0.5), (hit, (48, 55, 64, 67, 72), 1.05), (2.25, (53, 60, 65, 69), 0.24), (2.5, (55, 62, 67, 71), 0.24), (2.75, (48, 55, 64, 67, 72), 1.7)): P += [(at, brass(m, long, 0.2), 0.3 + 0.1 * i) for i, m in enumerate(chord)]
    for at, chord, long in ((0.45, (60, 64, 67, 72), 0.95), (hit - 0.08, (60, 64, 67, 72, 76), 1.5), (2.2, (65, 69, 72, 77), 0.75), (2.7, (60, 64, 67, 72, 76, 79), 2.7)): P += [(at, choir(m, long, 0.62), 0.5) for m in chord]
    for i, m in enumerate((72, 76, 79, 84, 88, 91, 96)): P += [(hit + 0.07 * i, bell(m, loud=0.17), 0.2 + 0.1 * i), (2.75 + 0.06 * i, bell(m, loud=0.19), 0.8 - 0.1 * i)]
    for i in range(14): P.append((3.4 + 0.11 * i, bell(int(rng.choice([84, 88, 91, 96, 100])), 1.2, 0.07), rng.uniform(0.1, 0.9)))
    P += [(0.45, drum(65, 0.9), 0.5), (hit, drum(65, 1.2), 0.5), (2.25, drum(87, 0.7), 0.4), (2.5, drum(98, 0.7), 0.6), (2.75, drum(65, 1.3), 0.5), (0.35, swell(hit - 0.35, 0.35), 0.5), (hit, cymbal(loud=0.3), 0.6), (2.75, cymbal(3.0, 0.34), 0.4)]
    return mix(6.2, P)


def firework(): n = int(1.3 * SR); t = np.arange(n) / SR; crack = band(rng.normal(0, 1, n), 1500, 9000) * (rng.random(n) < 0.0016 * np.exp(-t * 2.2) * 6) ; return mix(1.4, [(0, drum(58, 0.9, 0.9), 0.5), (0, band(rng.normal(0, 1, n), 120, 2500) * np.exp(-t * 11) * 0.8, 0.5), (0.12, np.convolve(crack, np.exp(-np.arange(300) / 40))[:n] * 0.5, 0.6)], 1.0, 0.3)


ALL = dict(triumph=triumph, firework=firework, gift=lambda: mix(1.3, [(0.07 * i, bell(m, 0.9, 0.5), 0.3 + 0.1 * i) for i, m in enumerate((96, 91, 88, 84, 79))], 0.8),
           **{f'ding_{k + 1}': (lambda k: lambda: mix(1.3, [(0.05 * i, bell(m + 12, 1.1, 0.6 - 0.1 * i), 0.4 + 0.1 * i) for i, m in enumerate(((60, 67), (64, 72), (67, 76, 79, 84))[k])] + [(0, brass(((60, 64, 67)[k]) + 12, 0.16, 0.25), 0.5)], 0.9))(k) for k in range(3)})
if __name__ == '__main__':
    for name, make in ALL.items():
        x = make(); assert np.isfinite(x).all() and np.abs(x).max() < 1; sf.write(f'{sys.argv[1]}/{name}.ogg', x, SR, format='OGG', subtype='VORBIS'); print(name, round(len(x) / SR, 1), 's, loudness', round(float(np.sqrt((x ** 2).mean())), 3))
