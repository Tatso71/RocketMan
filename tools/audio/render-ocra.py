"""Render the original 16-bar Ocra loop. Offline only.

Requires numpy, scipy and soundfile. Run from the repository root.
"""
from pathlib import Path

import numpy as np
from scipy import signal
import soundfile as sf

RATE = 48000
SIXTEENTH = 60 / 128 / 4
SAMPLES = RATE * 30
rng = np.random.default_rng(71)
tau = 2 * np.pi
music = np.zeros((SAMPLES, 2))
rhythm = np.zeros_like(music)
drums = np.zeros_like(music)

# Harmony in open voicings. The C major detour in the middle eight beats
# and the final A suspended chord lead back to the opening G major ninth.
chords = [
    (31, [50, 54, 57, 59, 62]), (30, [50, 54, 57, 62, 64]),
    (28, [50, 55, 59, 62, 66]), (33, [52, 57, 59, 62, 64]),
    (35, [50, 54, 57, 62, 66]), (33, [50, 54, 57, 62, 64]),
    (31, [50, 55, 59, 62, 66]), (33, [52, 55, 57, 61, 64]),
    (28, [50, 55, 59, 62, 66]), (35, [50, 54, 57, 59, 62]),
    (36, [52, 55, 59, 62, 67]), (33, [52, 55, 59, 61, 64]),
    (31, [50, 54, 57, 59, 62]), (30, [50, 54, 57, 62, 64]),
    (28, [50, 55, 59, 62, 66]), (33, [52, 55, 57, 62, 64]),
]

# (sixteenth within the bar, MIDI note, length in sixteenths)
melody = [
    [(0,74,3),(3,69,1.5),(6,71,2),(8,78,3),(12,76,2),(14,74,2)],
    [(0,69,5),(7,66,1),(8,69,2),(11,74,4)],
    [(0,71,3),(3,67,2),(6,69,1.5),(8,76,3),(12,74,2),(14,71,2)],
    [(0,69,6),(10,64,2),(12,69,2),(14,73,2)],
    [(0,74,3),(3,69,1.5),(6,71,2),(8,78,3),(12,76,2),(14,74,2)],
    [(0,81,4),(6,78,2),(8,76,3),(11,74,4)],
    [(0,71,3),(3,74,2),(6,78,2),(9,76,2),(12,74,2),(14,71,2)],
    [(0,73,5),(7,71,1.3),(9,69,4)],
    [(2,67,2),(4,71,4),(10,74,2),(12,76,3.8)],
    [(0,78,6),(8,74,2),(11,71,3)],
    [(0,67,3),(3,72,2),(6,76,2),(8,79,5),(14,76,2)],
    [(0,73,4),(6,71,2),(8,69,3),(12,73,2),(14,76,2)],
    [(0,74,3),(3,69,1.5),(6,71,2),(8,78,3),(12,76,2),(14,74,2)],
    [(0,81,5),(6,78,2),(8,76,3),(11,74,4)],
    [(0,79,3),(3,78,2),(6,76,2),(8,74,3),(12,71,3)],
    [(0,69,5),(6,71,2),(8,73,4),(13,64,1),(14,69,1),(15,73,1)],
]


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def noise(t, low, high):
    filt = signal.butter(2, (low, high), btype='bandpass', fs=RATE, output='sos')
    x = signal.sosfilt(filt, rng.standard_normal(len(t)))
    return x / np.std(x)


def put(track, step, x, gain, pan=0):
    # Wrap every note, including the release of the pick-up, over the seam.
    pos = round(SIXTEENTH * step * RATE) % SAMPLES
    y = (gain * x[:, None]) * np.sqrt([1 - pan, 1 + pan])
    n = min(len(x), SAMPLES - pos)
    track[pos:pos+n] += y[:n]
    track[:len(x)-n] += y[n:]


def envelope(t, length, attack, release):
    return (1 - np.exp(-t/attack)) * np.exp(-np.maximum(t-length, 0)/release)


def note(step, pitch, length, voice, gain, pan=0):
    dur = SIXTEENTH * length
    freq = 440 * 2**((pitch-69) / 12)
    out = music
    if voice == 'lead':
        # Breath, a short scoop and delayed vibrato on the held notes.
        t = time(dur + .28)
        a = tau*freq*(t + .00046*np.exp(-t*82) + .000102*np.sin(tau*5.7*t)*np.minimum(1,t*3))
        tone = np.sin(a) + .18*np.sin(2*a+.41) + .14*np.sin(3*a)*np.exp(-7*t)
        reed = .34*np.sin(a*1.003 + .27) + .018*noise(t, 1250, 4800)
        x = (tone+reed)*(.69+.31*np.exp(-10*t))*envelope(t, dur*.86, .010, .039)
    elif voice == 'glass':
        t = time(.98)
        a = tau*freq*t
        tone = np.sin(a+.36*np.sin(2.01*a)*np.exp(-12*t))
        x = (tone+.26*np.sin(3.015*a)*np.exp(-19*t)+.12*np.sin(5.36*a)*np.exp(-37*t))
        x *= (1-np.exp(-640*t))*np.exp(-t*7.7)
    elif voice == 'pad':
        t = time(dur+1.6)
        a = tau*freq*t
        x = .5*(np.sin(a*1.002)+np.sin(a*.998))+.17*np.sin(a*2.003)+.075*np.sin(a*3.001)
        x *= envelope(t,dur*.84,.14,.26)
    elif voice == 'pluck':
        t = time(.66)
        a = tau*freq*t
        x = np.sin(a+.75*np.exp(-23*t)*np.sin(a*2))+.28*np.sin(2*a)*np.exp(-11*t)
        x *= np.exp(-11*t)*(1-np.exp(-520*t))
    else:
        out = rhythm
        t = time(dur+.21)
        a = tau*freq*(t-.0007*np.exp(-t*110))
        x = np.tanh(1.48*np.sin(a)+.46*np.sin(2*a)+.24*np.sin(3*a)*np.exp(-12*t))
        x *= (1+.17*np.exp(-26*t))*envelope(t, dur*.84, .006, .027)
    put(out,step,x,gain,pan)


def drum_bar(bar, start):
    soft = 8 <= bar < 10
    kicks = [0,10] if soft else [0,6,10] if bar%2==0 else [0,7,10,14]
    for i in kicks:
        t = time(.46)
        a = tau*(51*t - 3.2*np.exp(-34*t) - .24*np.exp(-252*t))
        kick = np.tanh(1.6*np.sin(a)) * np.exp(-10.2*t) * (1-np.exp(-900*t))
        kick += .11*noise(t,1350,4200)*np.exp(-210*t)
        put(drums,start+i,kick,.63 if i==0 else .49)
    for i in ([12] if soft else [4,12]):
        t = time(.25)
        snap = sum(np.exp(-np.maximum(0,t-u)*135)*(t>=u) for u in [0,.009,.023])
        clap = noise(t,1150,7700)*(.36*snap+.32*np.exp(-22*t))
        clap += np.sin(tau*(182*t-.61*np.exp(-39*t)))*np.exp(-28*t)
        put(drums,start+i+.035,clap,.25,.065)
    for i in range(0,16,2):
        t = time(.25)
        gate = 25 if i==14 and bar%2 else 58
        hat = noise(t,6100,13300)*np.exp(-gate*t)*(1-np.exp(-t*740))
        put(drums,start+i+.02,hat,(.086 if i%4 else .037)*(.55 if soft else 1),.29)
        if not soft and i%4==2:
            put(drums,start+i+1.075,hat,.031,-.47)
    fill = [(3,365),(11,282)] if bar%4!=3 else [(3,365),(9,282),(11,334),(13,282),(15,180)]
    for i,f in fill:
        t = time(.32)
        a = tau*(f*t - .55*np.exp(-t*64))
        tap = (np.sin(a)+.46*np.sin(a*1.53)*np.exp(-33*t))*np.exp(-t*26)
        put(drums,start+i+.04,tap,.104,-.33 if i%3 else .4)


for bar,(root,chord) in enumerate(chords):
    start = bar*16
    drum_bar(bar,start)
    for i,pitch in enumerate(chord):
        note(start+i*.041,pitch,16,'pad',.047,-.63 if i%2 else .63)
    for i,k in enumerate([0,2,1,3,2,4,3,1]):
        note(start+2*i+.024,chord[k]+12,2,'pluck',.083 if i%2 else .048,.42*(-1)**i)
    for i in [2,6,10,14]:
        if i==14 and bar%4==3:
            continue
        for j in [1,3,4]:
            note(start+i+.026*j,chord[j],1,'pluck',.054,-.24)
    pattern = [(0,root,3.8),(5,root+12,1),(6,root,2.6),(10,root+7,2.1),(13,root,2.1)]
    if bar in (8,9):
        pattern = [(0,root,6.6),(8,root+7,3.5),(12,root+12,2)]
    if bar == 15:
        pattern = [(0,root,5),(6,root+12,1.8),(8,root,3),(12,root+7,1.4),(14,root-3,1.4)]
    for i,pitch,d in pattern:
        note(start+i,pitch,d,'bass',.312 if i==0 else .25)
    for i,pitch,d in melody[bar]:
        strength = min(1,d/4)
        note(start+i,pitch,d,'lead',.132+.047*strength,-.056)
        if d>=3 or bar in [8,9,10]:
            note(start+i,pitch+12,d,'glass',.059,.19)
    if bar in (3,7,11,15):
        t = time(.82)
        up = noise(t,2700,8700)*np.sin(t/.82*np.pi)**2
        put(music,start+10,up,.047,-.2)
    if bar in (0,4,12):
        t = time(1.1)
        put(music,start,noise(t,4400,12400)*np.exp(-5*t),.076,.35)

# Cyclic stereo echoes and a short, diffuse room. Tails continue through beat one.
wet = music + .178*np.roll(music[:,::-1],round(SIXTEENTH*3*RATE),axis=0)
wet += .08*np.roll(music,round(SIXTEENTH*6*RATE),axis=0)
for ch in range(2):
    t = time(1.54)
    room = noise(t,390,5500)*np.exp(-4.3*t)*(1-np.exp(-40*t))
    impulse = np.roll(room/np.linalg.norm(room),round(.018*RATE))
    impulse[:round(.018*RATE)] = 0
    source = music[:,ch]+.17*drums[:,ch]
    wet[:,ch] += .275*np.fft.irfft(np.fft.rfft(source)*np.fft.rfft(impulse,SAMPLES))
mix = wet+rhythm+drums
mix -= mix.mean(axis=0)
mix = .91*np.tanh(mix*1.46)
dst = Path('arcade/music/ocra.ogg')
dst.parent.mkdir(parents=True,exist_ok=True)
with sf.SoundFile(dst,'w',RATE,2,subtype='VORBIS',compression_level=.32) as stream:
    for offset in range(0,len(mix),4096):
        stream.write(mix[offset:offset+4096])
print(dst, sf.info(dst).frames, 'stereo frames at', RATE, 'Hz')
