"""Salto di cratere. Original 16-bar arcade loop at 128 BPM.

Run from the repository root with numpy, scipy and soundfile. The instruments
are synthesized here and played through a little 24 kHz sampler. Only the
finished 48 kHz stereo Ogg is needed by Godot.
"""
from pathlib import Path

import numpy as np
from scipy import signal
import soundfile as sf

RATE = 24_000
BPM = 128
STEP = 60 / BPM / 4
FRAMES = round(16 * 16 * STEP * RATE)
TAU = np.pi * 2
rng = np.random.default_rng(1347)
band = np.zeros((FRAMES, 2))
kit = np.zeros_like(band)


def seconds(duration):
    return np.arange(round(duration * RATE)) / RATE


def noise(t, low, high):
    filt = signal.butter(2, (low, high), btype='bandpass', fs=RATE, output='sos')
    x = signal.sosfilt(filt, rng.standard_normal(len(t)))
    return x / x.std()


def sample_bank():
    """Make one dry sample per instrument. Repitch it for each voice."""
    t = seconds(.80)
    hit = 1 - np.exp(-1250 * t)
    kick = np.sin(TAU * (54*t - 2.2*np.exp(-41*t) - .24*np.exp(-310*t)))
    kick = np.tanh(1.7 * kick) * np.exp(-17*t) + .21 * noise(t, 900, 3800) * np.exp(-116*t)
    rim = noise(t, 1100, 7800) * (.79*np.exp(-31*t) + .36*np.exp(-120*t))
    rim += np.sin(TAU * (232*t - .6*np.exp(-82*t))) * np.exp(-32*t)
    seeds = noise(t, 4100, 9800) * (1 - np.exp(-t*170)) * np.exp(-34*t)
    splash = noise(t, 3700, 10300) * (1 - np.exp(-t*61)) * np.exp(-7*t)

    # Stretched drum skin, a short muted slap and two hollow wood blocks.
    a = TAU * (146*t - .79*np.exp(-t*34) - .16*np.exp(-255*t))
    tom = np.sin(a) + .55*np.sin(1.53*a)*np.exp(-9*t) + .36*np.sin(2.33*a)*np.exp(-22*t)
    tom = (tom + .72*noise(t, 480, 3200)*np.exp(-105*t)) * np.exp(-13*t)
    a = TAU * (472*t - .12*np.exp(-190*t))
    wood = np.sin(a) + .82*np.sin(2.62*a) + .36*np.sin(4.14*a)
    wood = (wood + .64*noise(t, 700, 3800)*np.exp(-127*t)) * np.exp(-33*t)
    slap = noise(t, 750, 3500) + np.sin(a*.84) + .63*np.sin(a*1.21)
    slap *= np.exp(-42*t)

    # A pitch drop on the attack and two moving harmonics give the
    # thumbed bass its spring. The high notes double as octave pops.
    a = TAU * 73.416 * (t - .0015*np.exp(-69*t))
    bass = np.sin(a + .82*np.sin(2*a)*np.exp(-23*t))
    bass += .65*np.sin(2*a) + .42*np.sin(3*a)*np.exp(-7*t) + .22*np.sin(5*a)*np.exp(-22*t)
    bass += .25*noise(t, 650, 3100)*np.exp(-98*t)
    bass = np.tanh(1.18*bass) * (1 - np.exp(-620*t)) * np.exp(-2.2*t)

    # A rubbery horn opens its bell as the pitch scoops up. The answering
    # steel pan has a sharp octave and a slower, slightly detuned ring.
    a = TAU * 349.228 * (t + .00295*np.exp(-54*t) + .00031*np.sin(5.8*TAU*t))
    wah = (1 - np.exp(-90*t)) * np.exp(-10*t)
    horn = np.sin(a) + .67*np.sin(2*a+.4) + .43*np.sin(3*a)
    horn += wah * (.65*np.sin(4*a) + .43*np.sin(5*a) + .21*np.sin(7*a))
    horn = np.tanh(horn) * (1 - np.exp(-128*t)) * np.exp(-1.6*t)
    a = TAU * 392 * (t - .00024*np.exp(-39*t))
    pan = np.sin(a + .57*np.sin(1.007*a)*np.exp(-18*t)) + .44*np.sin(a*2.013)
    pan += .28*np.sin(3.008*a) + .25*np.sin(4.39*a)*np.exp(-27*t)
    pan = (pan + .16*noise(t, 900, 2900)*np.exp(-113*t)) * np.exp(-6.9*t)
    a = TAU * 261.626 * t
    chop = np.sin(a + 1.18*np.sin(a)*np.exp(-17*t)) + .39*np.sin(a*3.01)
    chop = (chop + .29*noise(t, 1400, 4200)*np.exp(-42*t)) * np.exp(-14*t)

    sounds = dict(kick=kick, rim=rim, seeds=seeds, splash=splash, tom=tom,
                  wood=wood, slap=slap, bass=bass, horn=horn, pan=pan, chop=chop)
    return {name: np.round(x*hit*1024)/1024 for name, x in sounds.items()}


BANK = sample_bank()
ROOTS = {'bass': 38, 'horn': 65, 'pan': 67, 'chop': 60}


def play(step, name, pitch, gain, pan=0, length=0):
    """Notes use MIDI pitch. Percussion uses offsets in semitones."""
    src = BANK[name]
    ratio = 2 ** ((pitch - ROOTS.get(name, 0)) / 12)
    end = round(STEP * length * RATE) if length else len(src)
    pos = np.arange(min(round(len(src) / ratio), end + 1800))
    cursor = pos*ratio
    if name == 'horn' and length > 2.2:
        # A quick downward lip bend on long notes.
        fall = np.maximum(0, pos - end + .066*RATE)
        cursor -= ratio * .18 * fall**2 / (.066*RATE)
    x = np.interp(cursor, np.arange(len(src)), src)
    if length:
        x *= np.exp(-np.maximum(pos-end, 0) / 320)
    x[-120:] *= np.linspace(1, 0, 120)
    y = (x[:, None] * gain) * np.sqrt([1 - pan, 1 + pan])
    # Slightly late sixteenths, and circular writes for tails and pickups.
    delay = .005 if step % 2 == 1 else 0
    start = round((STEP*step + delay + rng.uniform(-.002, .002)) * RATE) % FRAMES
    track = band if name in ROOTS else kit
    n = min(len(x), FRAMES - start)
    track[start:start+n] += y[:n]
    track[:len(x)-n] += y[n:]


# Four-bar drum conversations, with a different roll into each new phrase.
# Each character is a sixteenth, from low tom (L) to wood blocks (w,W).
DRUMS = [
    'L..w..M..h.W..S.',
    '..W.M..S.L.w.Hh.',
    'L..S..W..M.hw.H.',
    '.w.H..L.S..W.hM.',
]
FILLS = {
    1: 'M..w..L.H.HM.SML', 5: '.w.H..L.S.M.HHM.',
    9: 'L..H..M.W.S.HMLL', 13: '.M.w..W.L..H.MS.',
    15: 'L..w.M..HHM.SML.',
}
HITS = {
    'L': ('tom', -5, .315, -.19), 'M': ('tom', 3, .29, .46),
    'H': ('tom', 9, .225, -.49), 'h': ('tom', 10, .129, -.49),
    'w': ('wood', -2, .143, .61), 'W': ('wood', 5, .142, -.59),
    'S': ('slap', 0, .177, .27),
}


def drums(bar):
    start = bar * 16
    for i, hit in enumerate(FILLS.get(bar, DRUMS[bar % 4])):
        if hit != '.':
            play(start+i, *HITS[hit])
    for i in ((0, 6, 10) if bar % 2 == 0 else (0, 3, 8, 14)):
        play(start+i, 'kick', 0, .38 if i == 0 else .30)
    for i in (4, 12):
        if bar in (0, 1, 10, 11) or (bar in FILLS and i == 12):
            play(start+i, 'slap', 3, .149, .15)
        else:
            play(start+i, 'rim', -1 if i == 4 else 1, .132, -.06)
    for i in range(16):
        gain = (.032, .018, .061, .022)[i % 4]
        play(start+i, 'seeds', (0, 3, -2, 1)[i % 4], gain, .51 if i % 2 else -.38)
    if bar in (0, 4, 8, 12):
        for i, n in ((2, -6), (7, 2), (10, -5), (13, 4), (15, 2)):
            play(start+i, 'wood', n, .081 if i % 2 else .109, .51)
    if bar in (2, 10, 14):
        play(start, 'splash', -2, .072, .36)


# A two-bar drum and bass launch, eight bars of call and response,
# four bars with the pan out in front, then the hook and a turnaround.
# Chord, bass root and riff pattern for each bar.
PARTS = [
    ('Dm', 38, 0), ('Dm', 38, 1),
    ('Dm', 38, 0), ('Dm', 38, 1), ('G', 31, 0), ('G', 31, 1),
    ('Dm', 38, 0), ('Bb', 34, 2), ('C', 36, 2), ('A', 33, 3),
    ('F', 41, 2), ('C', 36, 1), ('G', 31, 2), ('A', 33, 3),
    ('Dm', 38, 0), ('A', 33, 3),
]
CHORDS = {
    'Dm': (53, 57, 62), 'G': (55, 59, 62), 'Bb': (53, 58, 62),
    'C': (55, 60, 64), 'A': (55, 61, 64), 'F': (53, 57, 60),
}
# (step, interval above the root, duration in sixteenths)
RIFFS = [
    [(0, 0, 2.2), (3, 12, 1), (6, 7, 1.5), (8, 10, 1), (10, 0, 2.8), (14, 7, 1.3)],
    [(0, 0, 2.8), (4, 10, 1), (6, 12, 2.4), (11, 6, .7), (12, 7, 1.5), (14, 10, 1.5)],
    [(0, 0, 2.5), (3, 7, 1.3), (6, 12, 2.8), (10, 0, 1.4), (12, 7, 1), (14, 12, 1.2)],
    [(0, 0, 2.8), (3, 7, 1.4), (6, 12, 2), (10, 7, 1), (12, 4, 1), (14, 0, 1.2)],
]
HOOK = [(0, 62, 1.4), (3, 65, 1.4), (6, 69, 2.1), (9, 68, .6), (10, 69, 2.8)]
HORNS = {
    2: HOOK,
    4: [(0, 67, 1.4), (3, 71, 1.4), (6, 74, 2.1), (9, 73, .6), (10, 74, 2.8)],
    6: HOOK,
    7: [(6, 65, 1.5), (10, 62, 1.4)],
    8: [(0, 64, 1.4), (3, 67, 1.4), (6, 72, 2.2), (10, 70, 1.7), (13, 67, 1.1)],
    9: [(0, 69, 2.6), (4, 64, 1.3), (6, 61, 2.6)],
    11: [(6, 60, 1.3), (10, 67, 1.8)],
    13: [(0, 64, 1.3), (3, 61, 1.3), (6, 57, 2.8)],
    14: HOOK,
    15: [(0, 69, 2), (3, 64, 1.5), (6, 61, 2.3)],
}
# The higher voice often picks up the last two notes of the previous bar.
PANS = {
    1: [(10, 57), (12, 60), (14, 61)],
    3: [(-2, 72), (0, 69), (3, 67), (6, 65), (8, 62), (12, 57), (14, 62)],
    5: [(-2, 77), (0, 74), (3, 71), (6, 69), (8, 67), (12, 62), (14, 65)],
    7: [(-2, 72), (0, 70), (3, 69), (6, 65), (10, 62), (12, 65), (14, 67)],
    9: [(8, 64), (10, 67), (12, 69), (14, 73)],
    10: [(0, 72), (3, 69), (6, 65), (9, 67), (10, 69), (14, 72)],
    11: [(0, 76), (3, 72), (6, 67), (10, 64), (12, 65), (14, 67)],
    12: [(0, 71), (3, 67), (6, 62), (9, 65), (10, 67), (14, 71)],
    13: [(0, 69), (6, 64), (10, 61), (12, 64), (14, 69)],
    15: [(8, 69), (10, 64), (12, 61), (14, 57)],
}

for bar, (chord, root, riff) in enumerate(PARTS):
    start = bar * 16
    drums(bar)
    for i, offset, length in RIFFS[riff]:
        play(start+i, 'bass', root+offset, .344 if offset == 0 else .283, 0, length)
    if bar >= 2:
        for i in ((2, 7, 11) if bar % 2 else (2, 6, 12, 14)):
            for pitch in CHORDS[chord]:
                play(start+i, 'chop', pitch, .084, -.44, 1)
    for i, pitch, length in HORNS.get(bar, []):
        play(start+i, 'horn', pitch, .228 if length > 1 else .166, -.20, length)
        if bar in (6, 8, 9, 14, 15):
            play(start+i+.055, 'horn', pitch-12.06, .115, .31, length*.91)
    for i, pitch in PANS.get(bar, []):
        play(start+i, 'pan', pitch, .253 if i % 2 == 0 else .215, .36, 2.4)

# Circular convolution keeps the room and the short stereo slapback
# running across the seam. Upsample through the same seam before export.
mix = band + kit + .16 * np.roll(band[:, ::-1], round(3 * STEP * RATE), axis=0)
for channel in range(2):
    t = seconds(.88)
    room = noise(t, 390, 5400) * np.exp(-7.3*t) * (1 - np.exp(-48*t))
    room[:round(.014 * RATE)] = 0
    impulse = np.fft.rfft(room / np.linalg.norm(room), FRAMES)
    source = band[:, channel] + .65 * kit[:, channel]
    mix[:, channel] += .29 * np.fft.irfft(np.fft.rfft(source) * impulse)
mix -= mix.mean(axis=0)
mix = .83 * np.tanh(mix * 1.28)
mix = signal.resample_poly(mix, 2, 1, axis=0, padtype='wrap')

# Start just before the first downbeat, close to zero in both channels.
tail = mix[-round(.06*RATE):-round(.012*RATE)]
cost = np.sum(tail[1:]**2 + np.diff(tail, axis=0)**2, axis=1)
mix = np.roll(mix, round(.06*RATE) - 1 - cost.argmin(), axis=0)
dst = Path('arcade/music/ocra.ogg')
with sf.SoundFile(dst, 'w', RATE*2, 2, subtype='VORBIS', compression_level=.28) as stream:
    for offset in range(0, len(mix), 4096):
        stream.write(mix[offset:offset+4096])
print(dst, sf.info(dst).frames, 'stereo frames at', RATE*2, 'Hz')
