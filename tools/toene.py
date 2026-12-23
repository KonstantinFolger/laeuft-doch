# Zusaetzliche Geraeusche, nur numpy. Aufruf: python tools/toene.py
import wave, os, numpy as np
R = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
rng = np.random.default_rng(5)
def tt(s): return np.arange(int(R * s)) / R
def save(n, x, peak=0.85):
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, n + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())
def noise(s, lo, hi):
    n = int(R * s); f = np.fft.rfftfreq(n, 1 / R); X = np.fft.rfft(rng.standard_normal(n))
    X *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); return np.fft.irfft(X, n)
t = tt(0.9)
sp = noise(0.9, 400, 5000) * np.exp(-t * 5) * np.minimum(t * 60, 1)
for k in range(26):
    a = rng.uniform(0.05, 0.7); f = rng.uniform(500, 1900); m = t > a
    sp[m] += 0.35 * np.sin(2 * np.pi * (f + 900 * (t[m] - a)) * (t[m] - a)) * np.exp(-(t[m] - a) * 45) * sp.std() * 3
save('splash', sp)
t = tt(0.3); save('slap', noise(0.3, 700, 6000) * np.exp(-t * 55) + 0.6 * noise(0.3, 150, 700) * np.exp(-t * 35))
t = tt(0.5); save('thud', np.sin(2 * np.pi * (45 * t + 50 * (1 - np.exp(-t * 25)) / 25)) * np.exp(-t * 11) * 1.2 + noise(0.5, 80, 900) * np.exp(-t * 30) * 0.8)
t = tt(1.0); q = np.where((t * 4) % 1 < 0.5, 620, 470); ph = np.cumsum(q) / R
save('alarm', np.tanh(3 * np.sin(2 * np.pi * ph)) * 0.5)
t = tt(2.0); m = sum(np.sin(2 * np.pi * 50 * k * t + k) / k ** 0.8 for k in range(1, 12)) * (1 + 0.25 * np.sin(2 * np.pi * 12 * t))
nz = noise(2.0, 100, 1500); w = np.minimum(1, np.minimum(t, 2.0 - t) * 20); save('motor', m + nz * 1.2 * w, 0.6)
t = tt(0.7); f = 330 * np.exp(-t * 1.2); v = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.03 * np.sin(2 * np.pi * 7 * t))) / R)
save('oof', np.tanh(2.5 * v) * np.exp(-t * 5) * np.minimum(t * 50, 1) + 0.2 * noise(0.7, 300, 2500) * np.exp(-t * 9))
print('Toene fertig')
