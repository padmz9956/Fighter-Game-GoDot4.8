#!/usr/bin/env python3
"""Procedural music + SFX generator for Neon Rivals.
Outputs OGG tracks and WAV effects into assets/audio.
"""
import os, math, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
RAW_DIR = os.path.join(ROOT, ".tools", "audio_raw")
for d in (MUSIC_DIR, SFX_DIR, RAW_DIR):
    os.makedirs(d, exist_ok=True)
rng = np.random.default_rng(1987)


# ----------------------------------------------------------------------------
# Basics
# ----------------------------------------------------------------------------
def mtof(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def phase_of(freq, n):
    if np.isscalar(freq):
        return freq * np.arange(n) / SR
    return np.cumsum(freq[:n]) / SR


def osc_sine(freq, n):
    return np.sin(2 * np.pi * phase_of(freq, n))


def osc_saw(freq, n):
    ph = phase_of(freq, n) % 1.0
    return 2.0 * ph - 1.0


def osc_square(freq, n, duty=0.5):
    ph = phase_of(freq, n) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def osc_tri(freq, n):
    ph = phase_of(freq, n) % 1.0
    return 4.0 * np.abs(ph - 0.5) - 1.0


def lp(x, cutoff, order=2):
    cutoff = max(30.0, min(cutoff, SR * 0.45))
    sos = butter(order, cutoff / (SR / 2), btype="low", output="sos")
    return sosfilt(sos, x)


def hp(x, cutoff, order=2):
    cutoff = max(20.0, min(cutoff, SR * 0.45))
    sos = butter(order, cutoff / (SR / 2), btype="high", output="sos")
    return sosfilt(sos, x)


def bp(x, lo, hi, order=2):
    lo = max(20.0, min(lo, SR * 0.45))
    hi = max(lo * 1.05, min(hi, SR * 0.47))
    sos = butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band", output="sos")
    return sosfilt(sos, x)


def env_adsr(n, a=0.005, d=0.08, s=0.7, r=0.08):
    a_n = max(1, int(a * SR))
    d_n = max(1, int(d * SR))
    r_n = max(1, int(r * SR))
    s_n = max(0, n - a_n - d_n - r_n)
    env = np.concatenate([
        np.linspace(0, 1, a_n, endpoint=False),
        np.linspace(1, s, d_n, endpoint=False),
        np.full(s_n, s),
        np.linspace(s, 0, r_n),
    ])
    if len(env) < n:
        env = np.pad(env, (0, n - len(env)))
    return env[:n]


def env_perc(n, decay=0.25, attack=0.002):
    t = np.arange(n) / SR
    a_n = max(1, int(attack * SR))
    env = np.exp(-t / max(0.001, decay))
    env[:a_n] *= np.linspace(0, 1, a_n)
    return env


def noise(n):
    return rng.uniform(-1, 1, n)


def soft_clip(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive)


# ----------------------------------------------------------------------------
# Instruments
# ----------------------------------------------------------------------------
def synth_bass(midi, dur, cutoff=900, drive=1.4, sub=0.55):
    n = int(dur * SR)
    f = mtof(midi)
    s = 0.65 * osc_saw(f, n) + 0.45 * osc_square(f, n, 0.42) + sub * osc_sine(f * 0.5, n)
    s = lp(s, cutoff, 2)
    s = soft_clip(s * drive, 1.2)
    env = env_adsr(n, 0.004, 0.07, 0.72, min(0.06, dur * 0.3))
    return s * env


def pulse_lead(midi, dur, wave_mix=0.6, vib=0.006, glide_from=None, bright=4200):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.full(n, mtof(midi), dtype=float)
    if glide_from is not None:
        f *= 1.0 + (glide_from - 1.0) * np.exp(-t * 26.0)
    vib_env = np.clip((t - 0.09) / 0.16, 0, 1)
    f = f * (1.0 + vib * vib_env * np.sin(2 * np.pi * 5.6 * t))
    s = wave_mix * osc_square(f, n, 0.38) + (1 - wave_mix) * osc_saw(f * 1.003, n)
    s += 0.25 * osc_square(f * 2.0, n, 0.5)
    s = lp(s, bright, 2)
    env = env_adsr(n, 0.008, 0.09, 0.72, min(0.1, dur * 0.25))
    return s * env


def brass_stab(midi, dur, cutoff=2600, detune=0.006):
    n = int(dur * SR)
    f = mtof(midi)
    s = (osc_saw(f, n) + osc_saw(f * (1 + detune), n) + osc_saw(f * (1 - detune * 0.7), n)) / 3.0
    s = lp(s, cutoff, 2)
    env = env_adsr(n, 0.012, 0.09, 0.65, min(0.1, dur * 0.3))
    return s * env


def power_chord(midi, dur, drive=2.2, cutoff=2300):
    n = int(dur * SR)
    f = mtof(midi)
    s = np.zeros(n)
    for ratio, g in ((1.0, 1.0), (1.4983, 0.8), (2.0, 0.7), (2.993, 0.35)):
        s += g * osc_saw(f * ratio * 1.002, n)
        s += g * 0.6 * osc_saw(f * ratio * 0.998, n)
    s = lp(s, cutoff, 2)
    s = soft_clip(s * drive, 1.1)
    env = env_adsr(n, 0.004, 0.16, 0.4, min(0.12, dur * 0.35))
    return s * env * 0.55


def pad_note(midi, dur, cutoff=1500, attack=0.35, release=0.5, detune=0.012):
    n = int((dur + release) * SR)
    f = mtof(midi)
    s = np.zeros(n)
    for d, g in ((-detune, 0.5), (-detune * 0.4, 0.7), (0.0, 1.0), (detune * 0.5, 0.7), (detune, 0.5)):
        s += g * osc_saw(f * (1 + d), n)
    s = lp(s / 3.4, cutoff, 2)
    env = np.ones(n)
    a_n = int(attack * SR)
    r_n = int(release * SR)
    env[:a_n] = np.linspace(0, 1, a_n) ** 1.4
    env[-r_n:] = np.linspace(1, 0, r_n) ** 1.7
    return s * env


def arp_pluck(midi, dur, cutoff=3600, wave_mix=0.45):
    n = int(dur * SR)
    f = mtof(midi)
    s = wave_mix * osc_square(f, n, 0.28) + (1 - wave_mix) * osc_saw(f * 1.004, n)
    s = lp(s, cutoff, 2)
    env = env_perc(n, max(0.03, dur * 0.42), 0.003)
    return s * env


def koto(midi, dur, bend=0.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = mtof(midi) * (1.0 + bend * np.exp(-t * 16.0))
    s = np.zeros(n)
    for k in range(1, 10):
        amp = 1.0 / (k ** 1.15)
        inharm = 1.0 + 0.0006 * k * k
        dec = 0.2 + 0.13 * k
        s += amp * np.sin(2 * np.pi * np.cumsum(f * k * inharm) / SR + 0.35 * k) * np.exp(-t / dec)
    # plectrum click
    click_n = min(n, int(0.012 * SR))
    s[:click_n] += bp(noise(click_n), 2400, 7000) * np.linspace(1, 0, click_n) * 0.5
    s[: int(0.002 * SR)] += 0
    env = np.ones(n)
    a_n = int(0.002 * SR)
    env[:a_n] = np.linspace(0, 1, a_n)
    env[-int(0.02 * SR):] *= np.linspace(1, 0, int(0.02 * SR))
    return s * env * 0.6


def shakuhachi(midi, dur, scoop=0.045, vib=0.011):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = mtof(midi)
    f_arr = f * (1.0 - scoop * np.exp(-t * 18.0) * 0.5)
    vib_env = np.clip((t - 0.15) / 0.3, 0, 1)
    f_arr = f_arr * (1.0 + vib * vib_env * np.sin(2 * np.pi * 5.2 * t + 0.4 * np.sin(2 * np.pi * 1.3 * t)))
    s = osc_sine(f_arr, n) + 0.34 * osc_sine(f_arr * 2, n) + 0.13 * osc_sine(f_arr * 3, n)
    s += 0.06 * osc_saw(f_arr, n)
    nz = bp(noise(n), f * 1.4, min(9000, f * 5.5), 2)
    breath = nz * (0.1 + 0.16 * np.exp(-t * 9.0))
    s = s + breath
    s = lp(s, 5200, 2)
    env = env_adsr(n, 0.045, 0.1, 0.8, min(0.16, dur * 0.3))
    return s * env * 0.62


def bell_note(midi, dur=0.8, bright=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = mtof(midi)
    s = (np.sin(2 * np.pi * f * t) * np.exp(-t / (dur * 0.34)) +
         0.45 * bright * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t / (dur * 0.14)) +
         0.22 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t / (dur * 0.07)))
    return s * 0.6


def riser(dur, f0=180, f1=1800, gain=0.5):
    n = int(dur * SR)
    t = np.arange(n) / SR
    sweep = f0 * (f1 / f0) ** (t / dur)
    s = 0.5 * osc_saw(sweep, n) + 0.4 * bp(noise(n), 400, 8000)
    env = (t / dur) ** 1.6 * 0.8
    env[-int(0.04 * SR):] *= np.linspace(1, 0, int(0.04 * SR))
    return lp(s, 5200) * env * gain


# ----------------------------------------------------------------------------
# Drums
# ----------------------------------------------------------------------------
def drum_kick(dur=0.34, f0=150, f1=46, punch=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 34.0)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9.5)
    click = bp(noise(n), 1500, 5000) * np.exp(-t * 160.0) * 0.35 * punch
    return soft_clip(body * 1.2 + click, 1.2) * 0.9


def drum_snare(dur=0.22, tone=188, snap=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * (tone + 55 * np.exp(-t * 42)) * t) * np.exp(-t * 22)
    nz = bp(noise(n), 900, 6500) * np.exp(-t * 16.5)
    s = 0.55 * body + 0.8 * snap * nz
    return soft_clip(s * 1.15, 1.1) * 0.7


def drum_clap(dur=0.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for delay in (0.0, 0.011, 0.022):
        start = int(delay * SR)
        seg = bp(noise(n - start), 1000, 4200) * np.exp(-t[: n - start] * 34)
        s[start:] += seg
    tail = bp(noise(n), 1000, 3800) * np.exp(-t * 15) * 0.55
    return soft_clip((s * 0.5 + tail) * 1.2, 1.1) * 0.5


def drum_hat(dur=0.045, open_=False):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = hp(noise(n), 7200, 3) * np.exp(-t / (dur * 0.45 if open_ else dur * 0.24))
    return s * 0.42


def drum_shaker(dur=0.06):
    n = int(dur * SR)
    t = np.arange(n) / SR
    return hp(noise(n), 5200, 2) * np.exp(-t / 0.018) * 0.25


def drum_taiko(dur=0.5, f=68, slap=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    fr = f * 1.0 + (f * 1.3) * np.exp(-t * 26.0)
    body = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 6.5)
    sub = np.sin(2 * np.pi * (f * 0.5) * t) * np.exp(-t * 5.0) * 0.45
    skin = bp(noise(n), 180, 1100) * np.exp(-t * 45) * 0.5 * slap
    return soft_clip((body + sub + skin) * 1.15, 1.25) * 0.85


def drum_rim(dur=0.06):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = bp(noise(n), 1700, 3800) * np.exp(-t * 95) + 0.6 * np.sin(2 * np.pi * 880 * t) * np.exp(-t * 120)
    return s * 0.45


def drum_crash(dur=1.6, bright=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = hp(noise(n), 3600, 2) * (np.exp(-t * 3.0) * 0.8 + np.exp(-t * 18.0) * 0.6)
    s += bp(noise(n), 520, 2200) * np.exp(-t * 7) * 0.22 * bright
    return s * 0.38


def gong(dur=2.4, f=82):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for ratio, amp, dec in ((1.0, 1.0, 1.1), (1.48, 0.6, 0.8), (2.05, 0.5, 0.65), (2.72, 0.37, 0.5),
                            (3.51, 0.28, 0.4), (4.33, 0.2, 0.3), (5.9, 0.12, 0.22)):
        s += amp * np.sin(2 * np.pi * f * ratio * t + 0.2 * ratio) * np.exp(-t / (dur * dec * 0.5))
    swell = bp(noise(n), 200, 2600) * (np.exp(-t * 2.0)) * 0.25
    s = s + swell
    s[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return s * 0.45


# ----------------------------------------------------------------------------
# Track mixer
# ----------------------------------------------------------------------------
class Track:
    def __init__(self, bpm, bars, beats_per_bar=4, loop=True):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.bars = bars
        self.bpb = beats_per_bar
        self.loop = loop
        self.dur = bars * beats_per_bar * self.beat
        self.n = int(round(self.dur * SR))
        self.L = np.zeros(self.n)
        self.R = np.zeros(self.n)
        self.rev = np.zeros(self.n)
        self.dly = np.zeros(self.n)

    def _place(self, arr, sig, start):
        start_n = int(round(start * SR))
        m = len(sig)
        if self.loop:
            start_n %= self.n
            first = min(m, self.n - start_n)
            arr[start_n:start_n + first] += sig[:first]
            if first < m:
                rest = sig[first:]
                # may be longer than buffer; wrap repeatedly
                pos = 0
                while pos < len(rest):
                    take = min(self.n, len(rest) - pos)
                    arr[:take] += rest[pos:pos + take]
                    pos += take
        else:
            if start_n >= self.n:
                return
            end = min(self.n, start_n + m)
            arr[start_n:end] += sig[: end - start_n]

    def add(self, sig, start, gain=1.0, pan=0.0, rev=0.0, dly=0.0):
        if len(sig) == 0:
            return
        gl = gain * (1.0 - pan if pan > 0 else 1.0)
        gr = gain * (1.0 + pan if pan < 0 else 1.0)
        self._place(self.L, sig * gl, start)
        self._place(self.R, sig * gr, start)
        if rev:
            self._place(self.rev, sig * rev * gain, start)
        if dly:
            self._place(self.dly, sig * dly * gain, start)

    def bt(self, bar, beat=0.0):
        return (bar * self.bpb + beat) * self.beat

    def finalize(self, target_peak=0.88):
        # Reverb impulse responses
        ir_dur = 1.9
        ir_n = int(ir_dur * SR)
        t = np.arange(ir_n) / SR
        irL = rng.normal(0, 1, ir_n) * np.exp(-t * 3.2)
        irR = rng.normal(0, 1, ir_n) * np.exp(-t * 3.2)
        irL = lp(hp(irL, 220), 4800) * 0.035
        irR = lp(hp(irR, 220), 4800) * 0.035
        if self.loop:
            # disable wrap on reverb convolution by adding tail into loop
            revL = fftconvolve(self.rev, irL)
            revR = fftconvolve(self.rev, irR)
            revL = self._wrap_long(revL)
            revR = self._wrap_long(revR)
        else:
            revL = fftconvolve(self.rev, irL)[: self.n]
            revR = fftconvolve(self.rev, irR)[: self.n]
        # Ping-pong delay
        d = self.beat * 0.75
        delayL = np.zeros(self.n)
        delayR = np.zeros(self.n)
        tap = 0.42
        for i in range(1, 5):
            g = tap ** i
            sig = self.dly * g
            offset = int(round(d * i * SR))
            if self.loop:
                delayL += np.roll(sig, offset) if i % 2 == 1 else np.zeros(self.n)
                delayR += np.roll(sig, offset) if i % 2 == 0 else np.zeros(self.n)
            else:
                if offset < self.n:
                    if i % 2 == 1:
                        delayL[offset:] += sig[: self.n - offset]
                    else:
                        delayR[offset:] += sig[: self.n - offset]
        # small stereo widening on the dry signal
        L = self.L + revL + delayL
        R = self.R + revR + delayR
        peak = max(np.max(np.abs(L)), np.max(np.abs(R)), 1e-6)
        L = np.tanh((L / peak) * 1.05) / np.tanh(1.05) * target_peak
        R = np.tanh((R / peak) * 1.05) / np.tanh(1.05) * target_peak
        if not self.loop:
            fade = int(0.04 * SR)
            L[-fade:] *= np.linspace(1, 0, fade)
            R[-fade:] *= np.linspace(1, 0, fade)
        return L, R

    def _wrap_long(self, x):
        if len(x) <= self.n:
            return x
        out = x[: self.n].copy()
        tail = x[self.n:]
        pos = 0
        while pos < len(tail):
            take = min(self.n, len(tail) - pos)
            out[:take] += tail[pos:pos + take]
            pos += take
        return out


def save_wav(path, L, R):
    data = np.stack([L, R], axis=1)
    data = np.clip(data, -1.0, 1.0)
    pcm = (data * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def save_wav_mono(path, x):
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def encode_ogg(wav_path, ogg_path, quality=5):
    subprocess.run([
        "ffmpeg", "-y", "-loglevel", "error", "-i", wav_path,
        "-c:a", "libvorbis", "-q:a", str(quality), ogg_path
    ], check=True)


# ----------------------------------------------------------------------------
# Drum pattern helpers
# ----------------------------------------------------------------------------
def add_drums(tr, bar, pattern, kick=None, snare=None, hat=None, clap=None, shaker=None, openhat=None):
    """pattern: dict of lists of beat offsets."""
    b = tr.beat
    for beat in pattern.get("kick", []):
        tr.add(kick or drum_kick(), tr.bt(bar, beat), 0.86)
    for beat in pattern.get("snare", []):
        tr.add(snare or drum_snare(), tr.bt(bar, beat), 0.62, rev=0.1)
    for beat in pattern.get("clap", []):
        tr.add(clap or drum_clap(), tr.bt(bar, beat), 0.5, pan=0.12, rev=0.15)
    for beat in pattern.get("hat", []):
        tr.add(hat or drum_hat(), tr.bt(bar, beat), 0.4, pan=-0.22)
    for beat in pattern.get("openhat", []):
        tr.add(openhat or drum_hat(0.17, True), tr.bt(bar, beat), 0.34, pan=0.2)
    for beat in pattern.get("shaker", []):
        tr.add(shaker or drum_shaker(), tr.bt(bar, beat), 0.3, pan=0.3)


# ----------------------------------------------------------------------------
# MUSIC: Main menu — "Midnight Harbor"
# ----------------------------------------------------------------------------
def make_menu():
    bpm = 104
    bars = 16
    tr = Track(bpm, bars)
    beat = tr.beat
    # chords: (root bass midi, chord midis, arp midis)
    chords = [
        (45, [57, 60, 64], [69, 72, 76, 72]),      # Am
        (41, [53, 57, 60], [65, 69, 72, 69]),      # F
        (48, [60, 64, 67], [72, 76, 79, 76]),      # C
        (43, [55, 59, 62], [67, 71, 74, 71]),      # G
    ]
    # Pads + bass + arp
    for bar in range(bars):
        root, ch, arp = chords[(bar // 2) % 4]
        # Pad, each chord held for 2 bars
        if bar % 2 == 0:
            for i, m in enumerate(ch):
                tr.add(pad_note(m + 12, 2 * 4 * beat - 0.1, cutoff=1450, attack=0.5, release=0.6),
                       tr.bt(bar, 0), 0.125, pan=(-0.45 + i * 0.45), rev=0.35)
        # Bass 8ths
        for step in range(8):
            b = step * 0.5
            midi = root - 12 + (12 if step in (3, 7) else 0)
            if bar < 2:
                if step not in (0, 3, 6):
                    continue
            tr.add(synth_bass(midi, beat * 0.46, cutoff=620 + 90 * (bar >= 4), drive=1.1, sub=0.6),
                   tr.bt(bar, b), 0.56)
        # Arp 16ths (fade in during intro)
        if bar >= 1:
            for step in range(16):
                m = arp[step % 4] + (12 if step % 8 >= 4 and bar >= 8 else 0)
                vel = 0.15 if bar < 4 else 0.2
                tr.add(arp_pluck(m, beat * 0.26, cutoff=2900 + 500 * (bar >= 8)),
                       tr.bt(bar, step * 0.25), vel, pan=0.32 if step % 2 == 0 else -0.32, rev=0.15, dly=0.12)
    # Drums
    for bar in range(2, bars):
        pat = {
            "hat": [i * 0.5 for i in range(8)],
            "openhat": [1.5, 3.5],
        }
        if bar >= 4:
            pat["kick"] = [0, 2, 2.5] if bar % 2 == 0 else [0, 1.5, 2.5]
            pat["snare"] = [1, 3]
            pat["shaker"] = [i * 0.25 for i in range(16)]
        else:
            pat["kick"] = [0, 2]
            pat["clap"] = [3]
        add_drums(tr, bar, pat)
        if bar in (3, 7, 11, 15):
            # little snare pickup
            for i, off in enumerate((3.5, 3.75)):
                tr.add(drum_snare(0.16, tone=205), tr.bt(bar, off), 0.32 + 0.08 * i, pan=0.1)
    # Lead melody (bars 4-15)
    # (bar, beat, midi, beats)
    melody = [
        # bars 4-7
        (4, 0, 76, 1.0), (4, 1.0, 74, 0.5), (4, 1.5, 76, 0.5), (4, 2.0, 79, 1.4), (4, 3.5, 76, 0.5),
        (5, 0, 74, 1.0), (5, 1.0, 72, 1.0), (5, 2.0, 71, 1.5), (5, 3.5, 69, 0.5),
        (6, 0, 76, 0.5), (6, 0.5, 79, 0.5), (6, 1.0, 81, 1.0), (6, 2.0, 79, 1.0), (6, 3.0, 76, 1.0),
        (7, 0, 74, 1.5), (7, 1.5, 71, 0.5), (7, 2.0, 74, 1.0), (7, 3.0, 76, 0.9),
        # bars 8-11
        (8, 0, 81, 1.0), (8, 1.0, 79, 0.5), (8, 1.5, 76, 0.5), (8, 2.0, 76, 1.2), (8, 3.25, 74, 0.75),
        (9, 0, 72, 0.5), (9, 0.5, 74, 0.5), (9, 1.0, 76, 1.5), (9, 2.5, 79, 1.0), (9, 3.5, 76, 0.5),
        (10, 0, 79, 0.5), (10, 0.5, 81, 0.5), (10, 1.0, 84, 1.2), (10, 2.5, 81, 0.5), (10, 3.0, 79, 1.0),
        (11, 0, 79, 1.0), (11, 1.0, 76, 0.5), (11, 1.5, 74, 0.5), (11, 2.0, 74, 1.6),
        # bars 12-15 (lift)
        (12, 0, 76, 0.5), (12, 0.5, 79, 0.5), (12, 1.0, 81, 1.0), (12, 2.0, 84, 1.5), (12, 3.5, 81, 0.5),
        (13, 0, 79, 1.0), (13, 1.0, 76, 1.0), (13, 2.0, 72, 1.0), (13, 3.0, 74, 0.5), (13, 3.5, 76, 0.5),
        (14, 0, 79, 0.5), (14, 0.5, 76, 0.5), (14, 1.0, 72, 1.0), (14, 2.0, 76, 1.0), (14, 3.0, 79, 1.0),
        (15, 0, 74, 1.5), (15, 1.5, 71, 0.5), (15, 2.0, 74, 1.0), (15, 3.0, 76, 1.0),
    ]
    for bar, b, m, d in melody:
        tr.add(pulse_lead(m, d * beat * 0.95, wave_mix=0.35, vib=0.007, bright=3600),
               tr.bt(bar, b), 0.22, pan=-0.06, rev=0.26, dly=0.32)
        # octave shimmer
        tr.add(bell_note(m + 12, 0.7, bright=0.7), tr.bt(bar, b), 0.085, pan=0.22, rev=0.3, dly=0.3)
    # Sparkle bells in bars 8-15
    for bar in range(8, bars, 2):
        root, ch, arp = chords[(bar // 2) % 4]
        for k in range(8):
            m = arp[k % 4] + 12
            tr.add(bell_note(m + (12 if k % 4 == 2 else 0), 0.5, 0.6),
                   tr.bt(bar, k * 0.5 + 0.25), 0.055, pan=-0.45 + 0.3 * (k % 3), rev=0.4, dly=0.25)
    # riser into lift
    tr.add(riser(2 * beat, 220, 1600, 0.42), tr.bt(11, 2.0), 0.55, rev=0.2)
    L, R = tr.finalize()
    wav = os.path.join(RAW_DIR, "menu.wav")
    save_wav(wav, L, R)
    encode_ogg(wav, os.path.join(MUSIC_DIR, "menu.ogg"), 5)


# ----------------------------------------------------------------------------
# MUSIC: Character select — "Choose Your Fate"
# ----------------------------------------------------------------------------
def make_select():
    bpm = 132
    bars = 16
    tr = Track(bpm, bars)
    beat = tr.beat
    # Em, C, G, D — 2 bars each, twice
    chords = [
        (40, [52, 55, 59], [64, 67, 71, 76]),   # Em
        (36, [48, 52, 55], [60, 64, 67, 72]),   # C
        (43, [55, 59, 62], [67, 71, 74, 79]),   # G
        (38, [50, 54, 57], [62, 66, 69, 74]),   # D
    ]
    for bar in range(bars):
        root, ch, arp = chords[(bar // 2) % 4]
        cycle = bar // 8
        # pad
        if bar % 2 == 0:
            for i, m in enumerate(ch):
                tr.add(pad_note(m + 12, 8 * beat - 0.1, cutoff=1900, attack=0.12, release=0.35),
                       tr.bt(bar, 0), 0.108, pan=-0.4 + i * 0.4, rev=0.25)
        # 16th bass
        for step in range(16):
            midi = root - 12 + (12 if step % 4 == 2 else (7 if step % 8 == 7 else 0))
            tr.add(synth_bass(midi, beat * 0.24, cutoff=900 + 500 * cycle, drive=1.5, sub=0.45),
                   tr.bt(bar, step * 0.25), 0.52 if step % 2 == 0 else 0.4)
        # bright arp
        for step in range(16):
            m = arp[step % 4] + 12
            tr.add(arp_pluck(m, beat * 0.23, cutoff=4400, wave_mix=0.55),
                   tr.bt(bar, step * 0.25), 0.165, pan=0.4 if step % 2 else -0.4, rev=0.16, dly=0.18)
        # chord stabs on offbeats
        for off in (0.75, 1.75, 2.75, 3.5):
            for i, m in enumerate(ch):
                tr.add(brass_stab(m + 12, beat * 0.16, cutoff=3200),
                       tr.bt(bar, off), 0.1, pan=-0.25 + 0.25 * i, rev=0.15)
        # drums
        pat = {
            "kick": [0, 1.0, 2.0, 3.0] if bar % 2 == 0 else [0, 1.0, 2.0, 2.75, 3.5],
            "snare": [1, 3],
            "clap": [1, 3],
            "hat": [i * 0.5 + 0.25 for i in range(8)],
            "openhat": [0.5, 1.5, 2.5, 3.5],
            "shaker": [i * 0.25 for i in range(16)],
        }
        add_drums(tr, bar, pat)
        if bar in (3, 7, 11, 15):
            for i in range(4):
                tr.add(drum_snare(0.14, tone=210), tr.bt(bar, 3.0 + i * 0.08), 0.22 + 0.05 * i, pan=-0.2 + 0.12 * i)
            tr.add(drum_crash(1.1), tr.bt(bar, 0), 0.42, rev=0.2)
        if bar % 8 == 7:
            tr.add(riser(beat * 1.0, 300, 2400, 0.5), tr.bt(bar, 3.0), 0.5, rev=0.2)
    # Lead hook
    hook = [
        (4, 0, 71, 0.5), (4, 0.5, 76, 0.5), (4, 1.0, 79, 0.75), (4, 1.75, 78, 0.25), (4, 2.0, 76, 1.0), (4, 3.0, 74, 0.5), (4, 3.5, 71, 0.5),
        (5, 0, 71, 0.5), (5, 0.5, 74, 0.5), (5, 1.0, 76, 1.0), (5, 2.0, 74, 0.5), (5, 2.5, 71, 0.5), (5, 3.0, 67, 1.0),
        (6, 0, 67, 0.5), (6, 0.5, 71, 0.5), (6, 1.0, 74, 0.75), (6, 1.75, 76, 0.25), (6, 2.0, 79, 1.0), (6, 3.0, 81, 0.5), (6, 3.5, 79, 0.5),
        (7, 0, 78, 0.5), (7, 0.5, 74, 0.5), (7, 1.0, 71, 1.0), (7, 2.0, 74, 0.5), (7, 2.5, 76, 0.5), (7, 3.0, 78, 0.75), (7, 3.75, 79, 0.25),
        (8, 0, 83, 1.0), (8, 1.0, 79, 0.5), (8, 1.5, 76, 0.5), (8, 2.0, 79, 0.5), (8, 2.5, 83, 0.5), (8, 3.0, 86, 0.75), (8, 3.75, 83, 0.25),
        (9, 0, 79, 0.5), (9, 0.5, 76, 0.5), (9, 1.0, 71, 1.0), (9, 2.0, 74, 0.5), (9, 2.5, 76, 0.5), (9, 3.0, 79, 1.0),
        (10, 0, 83, 0.5), (10, 0.5, 86, 0.5), (10, 1.0, 83, 0.75), (10, 1.75, 81, 0.25), (10, 2.0, 79, 0.5), (10, 2.5, 81, 0.5), (10, 3.0, 83, 1.0),
        (11, 0, 81, 0.5), (11, 0.5, 78, 0.5), (11, 1.0, 74, 1.0), (11, 2.0, 78, 0.5), (11, 2.5, 81, 0.5), (11, 3.0, 83, 0.5), (11, 3.5, 86, 0.5),
        (12, 0, 88, 1.0), (12, 1.0, 86, 0.5), (12, 1.5, 83, 0.5), (12, 2.0, 79, 1.0), (12, 3.0, 83, 0.5), (12, 3.5, 86, 0.5),
        (13, 0, 83, 0.5), (13, 0.5, 79, 0.5), (13, 1.0, 76, 1.0), (13, 2.0, 79, 0.5), (13, 2.5, 81, 0.5), (13, 3.0, 83, 1.0),
        (14, 0, 81, 0.5), (14, 0.5, 78, 0.5), (14, 1.0, 74, 1.0), (14, 2.0, 76, 0.5), (14, 2.5, 78, 0.5), (14, 3.0, 79, 1.0),
        (15, 0, 78, 0.5), (15, 0.5, 74, 0.5), (15, 1.0, 71, 1.0), (15, 2.0, 74, 0.5), (15, 2.5, 78, 0.5), (15, 3.0, 81, 1.0),
    ]
    for bar, b, m, d in hook:
        tr.add(pulse_lead(m, d * beat * 0.9, wave_mix=0.68, vib=0.005, bright=4600),
               tr.bt(bar, b), 0.24, pan=0.08, rev=0.22, dly=0.28)
        tr.add(pulse_lead(m - 12, d * beat * 0.9, wave_mix=0.2, vib=0.003, bright=2400),
               tr.bt(bar, b), 0.1, pan=-0.2, rev=0.1)
    L, R = tr.finalize()
    wav = os.path.join(RAW_DIR, "select.wav")
    save_wav(wav, L, R)
    encode_ogg(wav, os.path.join(MUSIC_DIR, "select.ogg"), 5)


# ----------------------------------------------------------------------------
# MUSIC: Harbor battle — "Pier Pressure"
# ----------------------------------------------------------------------------
def make_harbor():
    bpm = 144
    bars = 16
    tr = Track(bpm, bars)
    beat = tr.beat
    # Dm Dm Bb C | Dm Dm Bb A | Dm Dm Bb C | F C Gm A
    prog = [
        (38, 38, 38), (38, 38, 38), (34, 34, 34), (36, 36, 36),
        (38, 38, 38), (38, 38, 38), (34, 34, 34), (33, 33, 33),
        (38, 38, 38), (38, 38, 38), (34, 34, 34), (36, 36, 36),
        (41, 41, 41), (36, 36, 36), (43, 43, 43), (33, 33, 33),
    ]
    for bar in range(bars):
        root = prog[bar][0]
        # bass 16th rock pattern
        for step in range(16):
            if step % 4 == 3 and bar % 2 == 1:
                continue
            midi = root - 12 + (12 if step % 4 == 2 else (7 if step % 8 == 7 else 0))
            tr.add(synth_bass(midi, beat * 0.23, cutoff=1050, drive=1.8, sub=0.5),
                   tr.bt(bar, step * 0.25), 0.44 if step % 2 else 0.56)
        # power chord stabs
        hits = [(0.0, 0.55), (1.5, 0.3), (2.0, 0.45), (3.0, 0.35)] if bar % 2 == 0 else [(0.0, 0.5), (1.5, 0.35), (2.5, 0.45)]
        for off, dur_b in hits:
            tr.add(power_chord(root, dur_b * beat, drive=2.4, cutoff=2400),
                   tr.bt(bar, off), 0.3, pan=-0.15, rev=0.12)
        # driving drums
        pat = {
            "kick": [0, 1.5, 2.0, 3.25] if bar % 2 == 0 else [0, 1.0, 2.5, 3.0],
            "snare": [1, 3],
            "clap": [1, 3] if bar >= 8 else [],
            "hat": [i * 0.5 for i in range(8)],
            "openhat": [1.5, 3.5],
            "shaker": [i * 0.25 for i in range(16)] if bar >= 4 else [],
        }
        add_drums(tr, bar, pat)
        # crash every 8 bars
        if bar in (0, 8):
            tr.add(drum_crash(1.6), tr.bt(bar, 0), 0.46, rev=0.25)
        # tom fill
        if bar in (7, 15):
            for i, (off, f) in enumerate(((2.0, 120), (2.5, 105), (3.0, 88), (3.25, 100), (3.5, 80), (3.75, 68))):
                tr.add(drum_taiko(0.26, f=f, slap=0.9), tr.bt(bar, off), 0.45 + 0.05 * i, pan=-0.3 + 0.12 * i, rev=0.12)
        # little syncopated arp / organ in second half
        if bar >= 8:
            arp = [root + 24, root + 31, root + 36, root + 31, root + 24, root + 31, root + 36, root + 43]
            for step in range(8):
                tr.add(arp_pluck(arp[step], beat * 0.26, cutoff=3800, wave_mix=0.5),
                       tr.bt(bar, step * 0.5), 0.11, pan=0.38 if step % 2 else -0.38, rev=0.15, dly=0.12)
    # Lead theme
    lead = [
        # A
        (0, 0, 74, 1.0), (0, 1.0, 74, 0.5), (0, 1.5, 77, 0.5), (0, 2.0, 79, 1.0), (0, 3.0, 81, 0.5), (0, 3.5, 79, 0.5),
        (1, 0, 77, 1.0), (1, 1.0, 76, 0.5), (1, 1.5, 74, 1.5), (1, 3.25, 69, 0.75),
        (2, 0, 70, 1.0), (2, 1.0, 74, 0.5), (2, 1.5, 77, 0.5), (2, 2.0, 79, 1.0), (2, 3.0, 77, 1.0),
        (3, 0, 76, 1.0), (3, 1.0, 79, 1.0), (3, 2.0, 72, 1.5), (3, 3.5, 76, 0.5),
        (4, 0, 74, 0.5), (4, 0.5, 74, 0.5), (4, 1.0, 77, 0.5), (4, 1.5, 81, 1.0), (4, 2.5, 79, 0.5), (4, 3.0, 77, 1.0),
        (5, 0, 79, 0.5), (5, 0.5, 81, 0.5), (5, 1.0, 86, 1.0), (5, 2.0, 81, 1.0), (5, 3.0, 77, 0.5), (5, 3.5, 76, 0.5),
        (6, 0, 74, 1.0), (6, 1.0, 77, 0.5), (6, 1.5, 82, 1.0), (6, 2.5, 81, 0.5), (6, 3.0, 79, 0.5), (6, 3.5, 77, 0.5),
        (7, 0, 76, 1.0), (7, 1.0, 73, 1.0), (7, 2.0, 69, 2.0),
        # B
        (8, 0, 86, 0.5), (8, 0.5, 86, 0.5), (8, 1.0, 84, 0.5), (8, 1.5, 81, 0.5), (8, 2.0, 79, 0.5), (8, 2.5, 81, 0.5), (8, 3.0, 84, 1.0),
        (9, 0, 81, 1.0), (9, 1.0, 77, 0.5), (9, 1.5, 74, 0.5), (9, 2.0, 74, 0.5), (9, 2.5, 77, 0.5), (9, 3.0, 81, 1.0),
        (10, 0, 82, 1.0), (10, 1.0, 81, 0.5), (10, 1.5, 79, 0.5), (10, 2.0, 77, 0.5), (10, 2.5, 79, 0.5), (10, 3.0, 82, 1.0),
        (11, 0, 79, 1.0), (11, 1.0, 76, 0.5), (11, 1.5, 79, 0.5), (11, 2.0, 84, 1.0), (11, 3.0, 79, 1.0),
        (12, 0, 77, 1.0), (12, 1.0, 81, 1.0), (12, 2.0, 84, 1.0), (12, 3.0, 81, 1.0),
        (13, 0, 79, 1.0), (13, 1.0, 76, 1.0), (13, 2.0, 79, 0.5), (13, 2.5, 84, 0.5), (13, 3.0, 81, 1.0),
        (14, 0, 82, 0.5), (14, 0.5, 81, 0.5), (14, 1.0, 79, 0.5), (14, 1.5, 77, 0.5), (14, 2.0, 79, 0.5), (14, 2.5, 82, 0.5), (14, 3.0, 86, 1.0),
        (15, 0, 85, 0.5), (15, 0.5, 81, 0.5), (15, 1.0, 76, 0.5), (15, 1.5, 73, 0.5), (15, 2.0, 69, 1.5),
    ]
    for bar, b, m, d in lead:
        tr.add(pulse_lead(m, d * beat * 0.92, wave_mix=0.6, vib=0.006, bright=5000),
               tr.bt(bar, b), 0.3, pan=0.04, rev=0.22, dly=0.2)
        if bar >= 8:
            tr.add(pulse_lead(m - 12, d * beat * 0.92, wave_mix=0.25, vib=0.004, bright=3000),
                   tr.bt(bar, b), 0.115, pan=-0.22, rev=0.12)
    # fills / riser into B and loop
    tr.add(riser(beat * 2, 240, 2000, 0.45), tr.bt(7, 2.0), 0.5, rev=0.2)
    tr.add(riser(beat * 1.5, 300, 2400, 0.4), tr.bt(15, 2.5), 0.42, rev=0.2)
    L, R = tr.finalize()
    wav = os.path.join(RAW_DIR, "harbor.wav")
    save_wav(wav, L, R)
    encode_ogg(wav, os.path.join(MUSIC_DIR, "harbor.ogg"), 5)


# ----------------------------------------------------------------------------
# MUSIC: Temple battle — "Crimson Temple"
# ----------------------------------------------------------------------------
def make_temple():
    bpm = 150
    bars = 16
    tr = Track(bpm, bars)
    beat = tr.beat
    # F# minor-ish with hirajoshi colour (F# G# A C# D)
    fsharp = 42
    # bass roots per bar (F# F# D D | F# F# D D | B B D D | F# F# D D?) let's use loop of 8 twice
    roots = [30, 30, 26, 26, 35, 35, 38, 38, 30, 30, 26, 26, 35, 35, 38, 38]  # F#1 F#1 D1 D1 B1 B1 D2 D2
    # Intro gong + crash
    tr.add(gong(2.6, f=78), tr.bt(0, 0), 0.66, rev=0.35)
    tr.add(drum_crash(1.8), tr.bt(0, 0), 0.42, rev=0.3)
    for bar in range(bars):
        root = roots[bar]
        # drone / pad each 2 bars
        if bar % 2 == 0:
            chord = [54, 57, 61] if root in (30, 42) else ([50, 54, 57] if root == 26 else [47, 50, 54])
            if root == 38:
                chord = [50, 54, 57]
            for i, m in enumerate(chord):
                tr.add(pad_note(m + 12, 8 * beat - 0.15, cutoff=1200, attack=0.4, release=0.5),
                       tr.bt(bar, 0), 0.1, pan=-0.4 + i * 0.4, rev=0.3)
        # deep bass pulse (8th note)
        for step in range(8):
            midi = root + 12 + (12 if step in (3, 7) else 0)
            tr.add(synth_bass(midi, beat * 0.44, cutoff=520, drive=1.2, sub=0.75),
                   tr.bt(bar, step * 0.5), 0.52 if step % 2 == 0 else 0.38)
        # Koto ostinato 16ths
        if root in (30,):
            pattern = [66, 69, 73, 69, 66, 68, 69, 68, 66, 69, 73, 74, 73, 69, 68, 66]
        elif root == 26:
            pattern = [62, 66, 69, 66, 62, 64, 66, 64, 62, 66, 69, 71, 69, 66, 64, 62]
        elif root == 35:
            pattern = [59, 62, 66, 62, 59, 61, 62, 61, 59, 62, 66, 68, 66, 62, 61, 59]
        else:
            pattern = [62, 66, 69, 74, 69, 66, 64, 62, 61, 62, 64, 66, 68, 69, 73, 74]
        for step, m in enumerate(pattern):
            vel = 0.195 if step % 4 == 0 else (0.14 if step % 2 == 0 else 0.11)
            if bar < 2 and step % 4 not in (0, 2):
                continue
            tr.add(koto(m, beat * 0.46, bend=0.012 if step in (0, 8) else 0.0),
                   tr.bt(bar, step * 0.25), vel, pan=-0.28 + 0.1 * (step % 3), rev=0.2, dly=0.14)
        # backing arp (soft pluck) from bar 4
        if bar >= 4:
            for step in range(8):
                m = pattern[(step * 2) % 16] + 12
                tr.add(arp_pluck(m, beat * 0.24, cutoff=3600, wave_mix=0.45),
                       tr.bt(bar, step * 0.5 + 0.25), 0.075, pan=0.35 if step % 2 else -0.35, rev=0.2, dly=0.15)
        # Taiko groove
        big = [0.0, 2.0] if bar % 2 == 0 else [0.0, 1.5, 2.5]
        for off in big:
            tr.add(drum_taiko(0.5, f=64, slap=1.0), tr.bt(bar, off), 0.72, rev=0.12)
        if bar >= 2:
            small = [(0.75, 112, 0.34), (1.25, 104, 0.25), (1.75, 112, 0.3), (2.75, 108, 0.32), (3.25, 118, 0.24), (3.5, 104, 0.3), (3.75, 118, 0.34)]
            if bar % 2 == 1:
                small += [(1.0, 124, 0.26), (3.0, 120, 0.28)]
            for off, f, g in small:
                tr.add(drum_taiko(0.2, f=f, slap=0.8), tr.bt(bar, off), g, pan=0.25 * math.sin(off * 9), rev=0.1)
        if bar >= 4:
            for off in (1, 3):
                tr.add(drum_clap(), tr.bt(bar, off), 0.36, pan=0.1, rev=0.18)
            for off in (1, 3):
                tr.add(drum_rim(), tr.bt(bar, off), 0.3, pan=-0.2)
            for step in range(16):
                tr.add(drum_hat(0.035), tr.bt(bar, step * 0.25), 0.18 if step % 4 else 0.28, pan=0.3)
        if bar in (8, 12):
            tr.add(drum_crash(1.5), tr.bt(bar, 0), 0.4, rev=0.25)
        if bar in (7, 15):
            for i, off in enumerate((2.0, 2.25, 2.5, 2.75, 3.0, 3.25, 3.5, 3.75)):
                tr.add(drum_taiko(0.24, f=118 - i * 5, slap=0.9), tr.bt(bar, off), 0.3 + 0.04 * i, pan=-0.25 + 0.07 * i, rev=0.1)
    # Shakuhachi lead (F# hirajoshi: F# G# A C# D)
    flute = [
        # bars 4-7
        (4, 0, 85, 1.5), (4, 1.5, 83, 0.5), (4, 2.0, 81, 1.0), (4, 3.0, 80, 1.0),
        (5, 0, 81, 1.5), (5, 1.5, 85, 0.5), (5, 2.0, 88, 1.0), (5, 3.0, 85, 1.0),
        (6, 0, 83, 1.0), (6, 1.0, 85, 0.5), (6, 1.5, 86, 0.5), (6, 2.0, 90, 1.5), (6, 3.5, 86, 0.5),
        (7, 0, 85, 1.0), (7, 1.0, 81, 1.0), (7, 2.0, 80, 1.5), (7, 3.5, 78, 0.5),
        # bars 8-11
        (8, 0, 85, 0.75), (8, 0.75, 86, 0.25), (8, 1.0, 88, 1.0), (8, 2.0, 90, 1.0), (8, 3.0, 88, 0.5), (8, 3.5, 86, 0.5),
        (9, 0, 85, 1.0), (9, 1.0, 81, 0.5), (9, 1.5, 80, 0.5), (9, 2.0, 78, 1.5), (9, 3.5, 80, 0.5),
        (10, 0, 81, 0.5), (10, 0.5, 85, 0.5), (10, 1.0, 88, 1.0), (10, 2.0, 90, 0.5), (10, 2.5, 88, 0.5), (10, 3.0, 86, 1.0),
        (11, 0, 85, 1.0), (11, 1.0, 86, 0.5), (11, 1.5, 85, 0.5), (11, 2.0, 83, 1.5), (11, 3.5, 80, 0.5),
        # bars 12-15
        (12, 0, 90, 1.5), (12, 1.5, 88, 0.5), (12, 2.0, 86, 1.0), (12, 3.0, 85, 1.0),
        (13, 0, 86, 0.5), (13, 0.5, 85, 0.5), (13, 1.0, 83, 1.0), (13, 2.0, 81, 0.5), (13, 2.5, 80, 0.5), (13, 3.0, 78, 1.0),
        (14, 0, 81, 0.5), (14, 0.5, 83, 0.5), (14, 1.0, 85, 1.0), (14, 2.0, 88, 1.0), (14, 3.0, 90, 0.5), (14, 3.5, 88, 0.5),
        (15, 0, 86, 1.0), (15, 1.0, 85, 0.5), (15, 1.5, 83, 0.5), (15, 2.0, 81, 1.0), (15, 3.0, 78, 1.0),
    ]
    for bar, b, m, d in flute:
        tr.add(shakuhachi(m, d * beat * 0.97), tr.bt(bar, b), 0.42, pan=-0.06, rev=0.38, dly=0.26)
    # Koto lead flourishes at phrase ends
    for bar, b, notes in [
        (7, 2.0, [78, 80, 81, 85]), (11, 2.0, [80, 81, 83, 85]),
        (15, 2.0, [78, 80, 81, 83, 85, 86]), (3, 2.0, [66, 69, 73, 74]),
    ]:
        step = 0.25 / 2
        for i, m in enumerate(notes):
            tr.add(koto(m + 12, 0.5, bend=0.0), tr.bt(bar, b + i * step), 0.32, pan=0.3 - 0.08 * i, rev=0.3, dly=0.2)
    tr.add(riser(beat * 1.5, 220, 1700, 0.45), tr.bt(11, 2.5), 0.42, rev=0.2)
    L, R = tr.finalize()
    wav = os.path.join(RAW_DIR, "temple.wav")
    save_wav(wav, L, R)
    encode_ogg(wav, os.path.join(MUSIC_DIR, "temple.ogg"), 5)


# ----------------------------------------------------------------------------
# MUSIC: Victory + defeat stings
# ----------------------------------------------------------------------------
def make_stings():
    # Victory fanfare (~5s)
    bpm = 138
    tr = Track(bpm, 3, loop=False)
    beat = tr.beat
    # final fanfare: pickup then big D major chord
    seq = [(0.0, 62, 0.35), (0.35, 66, 0.35), (0.7, 69, 0.35), (1.05, 74, 0.55), (1.6, 78, 0.5), (2.1, 81, 0.6)]
    for b, m, d in seq:
        tr.add(brass_stab(m, d * beat * 1.1, cutoff=3200), b * beat, 0.52, pan=0.0, rev=0.3)
        tr.add(brass_stab(m - 12, d * beat * 1.1, cutoff=2200), b * beat, 0.36, pan=-0.2, rev=0.25)
        tr.add(drum_snare(0.15, tone=210), b * beat, 0.36, rev=0.2)
    # big chord at beat 4.4
    t0 = 2.75 * beat + 0.0
    for i, m in enumerate([50, 57, 62, 66, 69, 74]):
        tr.add(brass_stab(m, 2.2 * beat, cutoff=2800), 2.15 * beat, 0.3, pan=-0.4 + 0.16 * i, rev=0.35)
    tr.add(drum_crash(1.8), 2.15 * beat, 0.5, rev=0.3)
    tr.add(drum_taiko(0.7, f=62), 2.15 * beat, 0.75, rev=0.15)
    for off in (3.0, 3.5, 4.0, 4.25):
        tr.add(drum_snare(0.13, tone=215), off * beat, 0.28, rev=0.2)
        tr.add(brass_stab(74, 0.2, cutoff=3200), off * beat, 0.3, rev=0.3)
    L, R = tr.finalize(target_peak=0.85)
    wav = os.path.join(RAW_DIR, "victory.wav")
    save_wav(wav, L, R)
    encode_ogg(wav, os.path.join(MUSIC_DIR, "victory.ogg"), 5)

    # Defeat sting (~4s)
    tr = Track(96, 2, loop=False)
    beat = tr.beat
    for i, m in enumerate([57, 60, 64]):
        tr.add(pad_note(m, 1.8, cutoff=950, attack=0.25, release=0.9), 0.0, 0.22, pan=-0.3 + 0.3 * i, rev=0.4)
    for b, m in [(0.0, 69), (0.8, 67), (1.6, 65), (2.4, 62), (3.2, 57)]:
        tr.add(brass_stab(m, 0.9 * beat, cutoff=1400), b * beat, 0.4, rev=0.35)
        tr.add(drum_taiko(0.6, f=58, slap=0.4), b * beat, 0.5, rev=0.2)
    tr.add(gong(2.2, f=65), 3.2 * beat, 0.5, rev=0.3)
    L, R = tr.finalize(target_peak=0.82)
    wav = os.path.join(RAW_DIR, "defeat.wav")
    save_wav(wav, L, R)
    encode_ogg(wav, os.path.join(MUSIC_DIR, "defeat.ogg"), 5)


# ----------------------------------------------------------------------------
# SFX
# ----------------------------------------------------------------------------
def fade_edges(x, a=0.004, r=0.01):
    n = len(x)
    an = min(n // 2, int(a * SR))
    rn = min(n // 2, int(r * SR))
    if an:
        x[:an] *= np.linspace(0, 1, an)
    if rn:
        x[-rn:] *= np.linspace(1, 0, rn)
    return x


def norm(x, peak=0.85):
    m = np.max(np.abs(x))
    if m < 1e-6:
        return x
    return x / m * peak


def sfx_write(name, x, peak=0.85, stereo=False, pan=0.0):
    x = norm(np.asarray(x, dtype=float), peak)
    x = fade_edges(x)
    if stereo:
        gl = 1.0 - pan if pan > 0 else 1.0
        gr = 1.0 + pan if pan < 0 else 1.0
        L = x * gl
        R = x * gr
        paths = []
        # store mono content as stereo wav
        data = np.stack([L, R], axis=1)
        pcm = (np.clip(data, -1, 1) * 32767).astype(np.int16)
        with wave.open(os.path.join(SFX_DIR, name + ".wav"), "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    else:
        save_wav_mono(os.path.join(SFX_DIR, name + ".wav"), x)


def make_ui_sfx():
    # Kept apart from make_sfx so the menu sounds can be rebuilt without re-rolling the
    # noise-based effects. These four use fixed seeds only.
    # UI move: clean blip
    n = int(0.07 * SR); t = np.arange(n) / SR
    f = 760 + 520 * (t / (n / SR)) ** 0.7
    s = 0.7 * osc_square(f, n, 0.35) + 0.4 * osc_sine(f * 2, n)
    s *= np.exp(-t * 38)
    sfx_write("ui_move", lp(s, 5000), 0.55)
    # UI confirm: punchy rising C-major fanfare with a low thump and a bright tail
    n = int(0.64 * SR); s = np.zeros(n)
    for i, (off, midi, dur) in enumerate(((0.0, 72, 0.12), (0.055, 76, 0.12),
                                          (0.11, 79, 0.12), (0.165, 84, 0.44))):
        k = int(dur * SR); tt = np.arange(k) / SR; f = mtof(midi)
        seg = 0.55 * osc_saw(f, k) + 0.5 * osc_square(f, k, 0.38) + 0.35 * osc_sine(f * 2, k)
        seg += 0.3 * osc_saw(f * 0.5, k)
        env = (1.0 - np.exp(-tt * 900.0)) * np.exp(-tt * (7.5 if i == 3 else 22.0))
        seg = soft_clip(lp(seg, 5200) * env * (0.85 if i == 3 else 0.7), 1.2)
        st = int(off * SR); s[st:st + k] += seg[:n - st]
    tn = int(0.25 * SR); t = np.arange(tn) / SR
    thump = np.sin(2 * np.pi * np.cumsum(62 + 140 * np.exp(-t * 26.0)) / SR) * np.exp(-t * 14.0)
    s[:tn] += thump * 1.0
    cn = int(0.03 * SR); t = np.arange(cn) / SR
    click = bp(np.random.default_rng(4242).uniform(-1, 1, cn), 1800, 7000) * np.exp(-t * 150.0)
    s[:cn] += click * 0.25
    bs = int(0.165 * SR); bn = int(0.38 * SR)
    s[bs:bs + bn] += bell_note(96, 0.38, bright=0.9)[:bn] * 0.18
    sfx_write("ui_confirm", soft_clip(s, 1.3), 0.88)
    # UI back: soft falling octave with a warm tail and a downward airy sweep
    n = int(0.38 * SR); t = np.arange(n) / SR; u = t / (n / SR); s = np.zeros(n)
    for off, midi, dur in ((0.0, 76, 0.14), (0.09, 64, 0.26)):
        k = int(dur * SR); tt = np.arange(k) / SR; f = mtof(midi)
        glide = f * (1.0 + 0.06 * np.exp(-tt * 24.0))
        seg = 0.55 * osc_tri(glide, k) + 0.45 * osc_sine(glide, k) + 0.15 * osc_sine(glide * 0.5, k)
        seg *= (1.0 - np.exp(-tt * 500.0)) * np.exp(-tt * (11.0 if dur > 0.2 else 19.0))
        st = int(off * SR); s[st:st + k] += lp(seg, 1800)[:n - st]
    nz = np.random.default_rng(7331).uniform(-1, 1, n)
    air = np.zeros(n)
    for i, (lo, hi) in enumerate(((1500, 3400), (900, 2000), (500, 1200), (260, 700))):
        air += bp(nz, lo, hi) * np.exp(-((u - (0.12 + 0.24 * i)) / 0.2) ** 2)
    s += air * (1.0 - u) ** 0.8 * 0.2
    sfx_write("ui_back", s, 0.66)
    # selector tick
    n = int(0.045 * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * 1250 * t) * np.exp(-t * 90)
    sfx_write("select_tick", s, 0.5)


def make_sfx():
    make_ui_sfx()
    # whoosh light
    for name, dur, lo, hi, peak in (("whoosh_l", 0.13, 700, 5000, 0.45), ("whoosh_h", 0.22, 320, 4200, 0.65)):
        n = int(dur * SR); t = np.arange(n) / SR
        u = t / dur
        cut = lo * (hi / lo) ** np.sin(u * np.pi)
        # create by mixing bandpassed noises at different cutoffs with weights
        x = np.zeros(n)
        for k, frac in enumerate(np.linspace(0.1, 0.95, 6)):
            band = bp(noise(n), lo * (hi / lo) ** frac * 0.65, min(SR * 0.45, lo * (hi / lo) ** frac * 1.35))
            x += band * np.exp(-((u - frac) / 0.24) ** 2)
        x *= np.sin(u * np.pi) ** 1.4
        sfx_write(name, hp(x, 220), peak)
    # hit light
    n = int(0.14 * SR); t = np.arange(n) / SR
    body = np.sin(2 * np.pi * (150 + 160 * np.exp(-t * 55)) * t) * np.exp(-t * 36)
    crack = bp(noise(n), 1400, 6000) * np.exp(-t * 75) * 0.8
    s = soft_clip((body * 1.3 + crack) * 1.2, 1.6)
    sfx_write("hit_l", s, 0.85)
    # hit heavy
    n = int(0.26 * SR); t = np.arange(n) / SR
    body = np.sin(2 * np.pi * (86 + 150 * np.exp(-t * 38)) * t) * np.exp(-t * 18)
    mid = np.sin(2 * np.pi * 210 * t) * np.exp(-t * 32) * 0.45
    crack = bp(noise(n), 700, 5200) * np.exp(-t * 36) * 0.85
    crunch = bp(noise(n), 2000, 7500) * np.exp(-t * 90) * 0.5
    s = soft_clip((body * 1.4 + mid + crack + crunch) * 1.4, 2.0)
    s = np.concatenate([s, np.zeros(int(0.06 * SR))])
    sfx_write("hit_h", s, 0.95)
    # block
    n = int(0.14 * SR); t = np.arange(n) / SR
    click = bp(noise(n), 900, 5200) * np.exp(-t * 70)
    ring = (np.sin(2 * np.pi * 470 * t) + 0.6 * np.sin(2 * np.pi * 1180 * t)) * np.exp(-t * 42) * 0.45
    sfx_write("block", soft_clip((click + ring) * 1.2, 1.3), 0.72)
    # jump / land
    n = int(0.16 * SR); t = np.arange(n) / SR
    f = 240 * (2 ** (t / 0.16 * 0.9))
    s = (osc_square(f, n, 0.3) * 0.35 + osc_sine(f, n) * 0.5) * np.exp(-t * 14)
    sfx_write("jump", lp(s, 2600), 0.4)
    n = int(0.14 * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * (68 + 55 * np.exp(-t * 45)) * t) * np.exp(-t * 28) + bp(noise(n), 180, 1500) * np.exp(-t * 50) * 0.4
    sfx_write("land", lp(s, 1800), 0.55)
    # fireball launch
    n = int(0.46 * SR); t = np.arange(n) / SR
    rumble = lp(noise(n), 420) * (0.5 + 0.4 * np.sin(2 * np.pi * 24 * t)) * np.exp(-t * 6)
    whoosh = bp(noise(n), 500, 3600) * np.exp(-((t - 0.09) / 0.11) ** 2)
    sizzle = hp(noise(n), 4000) * np.exp(-t * 14) * 0.3
    sweep = osc_saw(160 * (3.2 ** np.clip(t / 0.35, 0, 1)), n) * np.exp(-t * 9) * 0.3
    s = soft_clip((rumble * 0.9 + whoosh * 0.9 + sizzle + lp(sweep, 1800)) * 1.2, 1.3)
    sfx_write("fireball", s, 0.8)
    # uppercut / DP whoosh rising
    n = int(0.4 * SR); t = np.arange(n) / SR
    u = t / 0.4
    f = 130 * (2 ** (u * 2.2))
    saws = osc_saw(f, n) * 0.5 + osc_square(f * 1.5, n, 0.3) * 0.25
    nz = bp(noise(n), 600, 5200) * 0.75
    env = np.sin(np.clip(u, 0, 1) * np.pi) ** 0.8
    s = soft_clip((lp(saws, 3200) + nz) * env * 1.4, 1.4)
    sfx_write("dp", s, 0.75)
    # projectile clash
    n = int(0.24 * SR); t = np.arange(n) / SR
    s = bp(noise(n), 800, 6000) * np.exp(-t * 26) + np.sin(2 * np.pi * (900 - 2500 * t) * t) * np.exp(-t * 30) * 0.5
    sfx_write("clash", soft_clip(s * 1.3, 1.4), 0.72)
    # super activation (rising charge + shimmer)
    n = int(0.9 * SR); t = np.arange(n) / SR
    u = t / 0.9
    f = 110 * (2 ** (u * 3.0))
    ch = (osc_saw(f, n) * 0.6 + osc_saw(f * 1.5, n) * 0.35 + osc_sine(f, n) * 0.5)
    ch = lp(ch, 4800) * (u ** 1.5)
    shimmer = np.zeros(n)
    for i, m in enumerate([72, 76, 79, 84, 88, 91]):
        st = int(u.size * (0.35 + 0.08 * i)); k = n - st
        if k > 0:
            tt = np.arange(k) / SR
            shimmer[st:] += bell_note(m + 12, 0.6)[:k] * (0.22 + 0.02 * i)
    boom_t = int(0.72 * SR); k = n - boom_t; tt = np.arange(k) / SR
    boom = np.sin(2 * np.pi * (55 + 90 * np.exp(-tt * 30)) * tt) * np.exp(-tt * 9) + bp(noise(k), 400, 5000) * np.exp(-tt * 16) * 0.5
    out = np.zeros(n + int(0.25 * SR))
    out[:n] += ch * 0.6 + shimmer
    out[boom_t:boom_t + k] += soft_clip(boom * 1.5, 1.5) * 0.85
    sfx_write("super", out, 0.88)
    # KO boom with ring-out tail
    n = int(1.5 * SR); t = np.arange(n) / SR
    boom = np.sin(2 * np.pi * (48 + 120 * np.exp(-t * 22)) * t) * np.exp(-t * 5.5) * 1.2
    boom += bp(noise(n), 160, 2800) * np.exp(-t * 9) * 0.7
    crash = hp(noise(n), 3600) * np.exp(-t * 3.4) * 0.35
    ring = np.zeros(n)
    for m in (50, 54, 57, 62):
        ring += bell_note(m + 12, 1.5, 0.6) * 0.2
    s = soft_clip(boom * 1.4, 1.8) + crash + ring
    sfx_write("ko", s, 0.92)
    # round gong / bell
    n = int(1.1 * SR); t = np.arange(n) / SR
    s = gong(1.1, f=150) * 0.8 + bell_note(74, 1.1, 0.8) * 0.35
    sfx_write("round_start", s, 0.72)
    # fight bell
    n = int(0.65 * SR); t = np.arange(n) / SR
    s = bell_note(81, 0.65, 1.1) * 0.8 + bell_note(88, 0.65, 0.9) * 0.35
    sfx_write("fight", s, 0.78)
    # timer tick
    n = int(0.07 * SR); t = np.arange(n) / SR
    s = (np.sin(2 * np.pi * 1040 * t) + 0.5 * np.sin(2 * np.pi * 2080 * t)) * np.exp(-t * 65)
    sfx_write("timer_tick", s, 0.5)
    # perfect sparkle
    n = int(0.8 * SR); s = np.zeros(n)
    for i, m in enumerate([72, 76, 79, 84, 88, 91, 96]):
        st = int(i * 0.055 * SR); k = min(n - st, int(0.55 * SR))
        if k > 0:
            s[st:st + k] += bell_note(m, 0.55, 0.9)[:k] * (0.7 - i * 0.04)
    sfx_write("perfect", s, 0.7)
    # pause/open
    n = int(0.12 * SR); t = np.arange(n) / SR
    s = (osc_sine(520, n) + 0.35 * osc_square(1040, n, 0.3)) * np.exp(-t * 22)
    sfx_write("pause", lp(s, 3600), 0.5)
    # next-bout whoosh/impact riser
    n = int(0.6 * SR); t = np.arange(n) / SR
    u = t / 0.6
    s = riser(0.6, 200, 2600, 0.9)
    sfx_write("whoosh_long", s, 0.7)


def main():
    print("Rendering music...")
    make_menu(); print("  menu done")
    make_select(); print("  select done")
    make_harbor(); print("  harbor done")
    make_temple(); print("  temple done")
    make_stings(); print("  stings done")
    print("Rendering SFX...")
    make_sfx(); print("  sfx done")
    for d in (MUSIC_DIR, SFX_DIR):
        print(d)
        for f in sorted(os.listdir(d)):
            p = os.path.join(d, f)
            print(f"  {f:22s} {os.path.getsize(p)/1024:7.1f} KB")


if __name__ == "__main__":
    main()
