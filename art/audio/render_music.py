"""Render Dark Port's original puzzle scores with Python, NumPy and FFmpeg."""

from pathlib import Path
import subprocess

import numpy as np


RATE = 32000
TAU = 2 * np.pi
OUTPUT = Path(__file__).resolve().parents[2] / "assets" / "audio"


def timeline(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def pitch(note):
    return 440 * 2 ** ((note - 69) / 12)


def place(mix, start, sound, pan=.5):
    """Pan from left (0) to right (1) and carry tails over the loop point."""
    offset = round(start * RATE) % len(mix)
    split = min(len(sound), len(mix) - offset)
    angle = pan * np.pi / 2
    stereo = sound[:, None] * np.array([np.cos(angle), np.sin(angle)])
    mix[offset:offset + split] += stereo[:split]
    mix[:len(sound) - split] += stereo[split:]


def gate(t, attack, release):
    length = len(t) / RATE
    return np.minimum(t / attack, 1) * np.minimum((length - t) / release, 1)


def bass_key(note, hold):
    t = timeline(hold + .13)
    phase = TAU * pitch(note) * t
    # The filter-like harmonic decay gives the step sequencer a rounded attack.
    sound = np.sin(phase) + .46 * np.sin(2 * phase) * np.exp(-3 * t)
    sound += .36 * np.sin(3 * phase) * np.exp(-6 * t)
    sound += .18 * np.sin(5 * phase) * np.exp(-11 * t)
    return sound * gate(t, .018, .13) * (.62 + .38 * np.exp(-9 * t))


def routing(mix):
    # Sixteen bars of 5/4 at 80 BPM. The bass marks 3+2, while a softer
    # second sequencer slips into the gaps and briefly overtakes it.
    beat = .75
    roots = [43, 43, 46, 48, 43, 50, 48, 41, 39, 46, 41, 41, 43, 46, 48, 50]
    for bar, root in enumerate(roots):
        start = bar * 5 * beat
        steps = [(0, 0, .78), (1.5, 7, .35), (3, 12, .6), (4.5, 7, .28)]
        if 8 <= bar < 12:
            steps = [(0, 0, 1.45), (3, 7, .66)]
        for position, interval, hold in steps:
            place(mix, start + position * beat, .46 * bass_key(root + interval, hold * beat))

        replies = [(1, 19), (2.5, 15), (4, 14)] if bar % 2 == 0 else [(2, 14), (3.5, 15)]
        if bar in (5, 6, 13, 14):
            replies += [(3.75, 19), (4.25, 22), (4.75, 24)]
        if 8 <= bar < 12:
            replies = [(2.5, 19)] if bar % 2 else []
        for position, interval in replies:
            tone = bass_key(root + interval, .12)
            place(mix, start + position * beat, .19 * tone, .64)
            place(mix, start + position * beat + .20, .038 * tone, .32)


def drum(hz, length, bend):
    t = timeline(length)
    phase = TAU * (hz * t + bend * .045 * (1 - np.exp(-t / .045)))
    membrane = np.sin(phase) + .51 * np.sin(1.57 * phase) * np.exp(-t / .09)
    membrane += .32 * np.sin(2.41 * phase) * np.exp(-t / .15)
    return membrane * gate(t, .006, .06) * np.exp(-4.3 * t / length)


def feedback(mix):
    # Half-time dub. Long rests belong to the delay line: first a low skin
    # drum, then a crooked rim figure, then an offbeat electric-key chord.
    beat = 2 / 3
    low, rim, tom = drum(91, .66, 75), drum(425, .115, 92), drum(176, .42, 56)
    chords = [(55, 58, 62, 65), (55, 60, 63, 67), (53, 58, 62, 65), (53, 57, 60, 63)]
    for bar in range(24):
        start = 4 * beat * bar
        place(mix, start, .67 * low, .48)
        if bar % 4 in (1, 3):
            place(mix, start + 3.5 * beat, .31 * tom, .42)
        if 12 <= bar < 15:
            continue
        for repeat, gain in enumerate((.58, .31, .17, .085, .035)):
            place(mix, start + (2 + repeat * .75) * beat, gain * rim,
                  (.49, .72, .30)[repeat % 3])
        if bar % 4 == 3:
            for offset, gain in ((2.75, .31), (3.25, .23), (3.75, .17)):
                place(mix, start + offset * beat, gain * tom, .61)
        if bar % 3 != 1:
            t = timeline(.85)
            chord = np.zeros(len(t))
            for note in chords[(bar // 3) % 4]:
                phase = TAU * pitch(note) * t
                chord += np.sin(phase + 1.1 * np.exp(-9 * t) * np.sin(2 * phase))
            chord *= gate(t, .012, .16) * np.exp(-6.3 * t) / 4
            for repeat, gain in enumerate((.50, .23, .10, .045)):
                place(mix, start + (.5 + .75 * repeat) * beat, gain * chord,
                      (.55, .24, .72)[repeat % 3])


def bowed(note, length, slide=0):
    t = timeline(length)
    # Integrate a slow portamento, then let the pitch settle under the bow.
    sweep = slide * (1 - np.exp(-t / 1.45))
    hz = pitch(note + sweep + .036 * np.sin(TAU * 4.1 * t))
    phase = TAU / RATE * np.cumsum(hz)
    sound = np.zeros(len(t))
    for harmonic, weight in enumerate((1, .58, .43, .16, .21, .12, .09), start=1):
        breath = .87 + .13 * np.cos(.68 * t + harmonic)
        sound += weight * breath * np.sin(harmonic * phase)
    return sound * np.sin(np.pi * t / length) ** 1.65


def reach(mix):
    # A through-composed, unmetered duet. The upper voice comes in after
    # each low bow stroke, rising into the wide register at the midpoint.
    lower = [(-4, 43, 17), (11, 46, 13), (22, 48, 12), (32, 44, 16),
             (46, 41, 12), (57, 39, 10), (66, 43, 11)]
    upper = [(2, 62, 9, -2), (14, 58, 11, 2), (27, 63, 7, 0),
             (34, 67, 11, 3), (41, 74, 9, -2), (53, 65, 8, -2),
             (64, 58, 9, 2)]
    for start, note, length in lower:
        place(mix, start, .45 * bowed(note, length), .43)
    for start, note, length, slide in upper:
        voice = bowed(note, length, slide)
        place(mix, start, .24 * voice, .64)
        place(mix, start + 1.1, .055 * voice, .30)


def transmission(note, length, sweep, rng):
    t = timeline(length)
    progress = t / length
    phase = TAU / RATE * np.cumsum(pitch(note + sweep * progress ** 1.6))
    # Narrow bands of radio noise surround a bending carrier. Each burst
    # has a new texture, even when the two stations answer on the same pitch.
    noise = rng.normal(size=len(t))
    spectrum = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(len(t), 1 / RATE)
    band = np.exp(-.5 * ((freqs - 1550) / 430) ** 2)
    static = np.fft.irfft(spectrum * band, n=len(t))
    signal = np.sin(phase + .7 * np.sin(.5 * phase)) + .65 * static
    return signal * np.sin(np.pi * progress) ** 1.8


def harp_note(note, length):
    t = timeline(length)
    phase = TAU * pitch(note) * t
    # Two strings ring together. Their higher partials fall away first.
    body = np.sin(phase) + .24 * np.sin(phase * 1.002)
    body += .29 * np.sin(2 * phase) * np.exp(-2.8 * t)
    body += .16 * np.sin(3 * phase) * np.exp(-4.6 * t)
    return body * gate(t, .032, .22) * np.exp(-2.4 * t / length)


def antenna_shower(mix, start, phrase):
    # The cloud follows one statement of the harp tune. Each pluck sounds
    # first, then grains answer an octave or a fifth above it in subdivisions
    # of that note's beat. Only the radio texture varies from grain to grain.
    rng = np.random.default_rng(772)
    counts = (2, 5, 14, 9)
    for i, (offset, note, length) in enumerate(phrase):
        span = phrase[i + 1][0] - offset if i + 1 < len(phrase) else length
        step = (span - .12) / counts[i]
        for j in range(counts[i]):
            time = offset + .12 + j * step
            progress = time / (phrase[-1][0] + phrase[-1][2])
            swell = np.sin(np.pi * progress) ** 2
            overtone = (12, 19, 12, 24)[j % 4]
            grain = transmission(note + overtone, min(step * .85, .15), 1.8, rng)
            gain = .032 + .085 * swell * (1 - .20 * (j % 2))
            place(mix, start + time, gain * grain, .18 + .64 * progress)


def antenna_refrain(mix):
    # B-D-G-E. Two pickups lead to a held G and a falling answer. Use the
    # same rhythm on each return so the phrase survives the radio interruptions.
    theme = [(0, 59, .76), (.56, 62, .98), (1.44, 67, 1.98), (3.40, 64, 2.16)]
    lift = [(0, 59, .76), (.56, 62, .98), (1.44, 69, 1.98), (3.40, 67, 2.16)]
    # The two long notes answer the theme in the late, harp-only passage.
    answer = [(0, 62, 1.46), (1.72, 59, 2.05)]
    shower_start = 27.0
    phrases = [(1.85, theme, 52), (10.95, theme, 48), (18.15, lift, 50),
               (shower_start, theme, 52), (33.10, answer, None),
               (40.20, lift, 55), (48.10, answer, None), (53.95, theme[:2], None),
               (57.95, lift, 48), (65.95, theme, 52)]
    for start, phrase, bass in phrases:
        for offset, note, length in phrase:
            sound = harp_note(note, length)
            place(mix, start + offset, .18 * sound, .48)
            place(mix, start + offset + .17, .026 * sound, .60)
        if bass is not None:
            place(mix, start + 1.44, .085 * harp_note(bass, 3.25), .44)
    antenna_shower(mix, shower_start, theme)


def antennas(mix):
    antenna_refrain(mix)
    rng = np.random.default_rng(771)
    # Each rest hosts one call. Replies share its bearing and pitch contour,
    # with shorter, softer pulses so a double or triple sounds like one voice.
    calls = [(.25, 1.50, (0,)), (8.05, 10.65, (0, -3)),
             (16.85, 18.00, (0,)), (24.20, 26.60, (0,)),
             (37.40, 40.00, (0, 3, -2)), (46.15, 47.80, (0,)),
             (52.22, 53.72, (0,)), (56.12, 57.72, (0,)),
             (63.85, 65.65, (0, -5))]
    for earliest, latest_end, intervals in calls:
        lengths = [rng.uniform(.36, .68)] + list(rng.uniform(.18, .34, len(intervals) - 1))
        gaps = rng.uniform(.17, .30, len(intervals) - 1)
        start = rng.uniform(earliest, latest_end - sum(lengths) - sum(gaps))
        note = rng.choice([64, 66, 69, 73, 76, 78, 80])
        sweep = rng.choice([-1, 1]) * rng.uniform(2.5, 8.5)
        gain = rng.uniform(.15, .21)
        pan = rng.uniform(.17, .83)
        for pulse, (interval, length) in enumerate(zip(intervals, lengths)):
            if pulse:
                start += lengths[pulse - 1] + gaps[pulse - 1]
            sound = transmission(note + interval, length, sweep * .82 ** pulse, rng)
            place(mix, start, gain * .78 ** pulse * sound, pan)


def vector(note, length, bend=0):
    # Each oscillator locks to pitch from a different direction. Sweep the
    # modulation index back up as the note breaks into shorter packets.
    t = timeline(length)
    u = t / length
    phase = TAU / RATE * np.cumsum(pitch(note + bend * np.exp(-24 * t)))
    index = .35 + 1.1 * np.exp(-10 * t) + .9 * np.sin(np.pi * u) ** 4
    carrier = np.sin(phase + index * np.sin(2 * phase + .35 * np.sin(phase * .5)))
    carrier += .28 * np.sin(phase * 1.006 + index * np.sin(phase))
    pulses = .58 + .42 * np.cos(TAU * (4 * t + 5 * t ** 2))
    return carrier * gate(t, .016, .18) * np.exp(-2.6 * u) * (1 - u + u * pulses)


def branching(mix):
    # The lower sequencer sends a three-note query. Its answer arrives on
    # the opposite channel, with the frequency sweep inverted.
    step = .375
    roots = (45, 41, 48, 43, 45, 50, 41, 43, 50, 48, 41, 40, 45, 41, 43, 40)
    calls = [(59, 60, 67), (59, 64, 69), (55, 62, 66), (57, 59, 64)]
    replies = [(69, 67, 64), (64, 60, 57), (67, 72, 69), (62, 59, 55)]
    for phrase, root in enumerate(roots):
        start = 12 * step * phrase
        middle = 8 <= phrase < 12
        left = .68 if middle else .32
        for offset, interval in [(0, 0), (3, 7), (6, 12), (10, 7)]:
            if phrase in (7, 11, 15) and offset > 3:
                continue
            place(mix, start + offset * step, .39 * vector(root + interval, 1.65, -2))
        # Send a burst of eight notes back across the stereo field.
        if phrase % 4 in (0, 2):
            for j, interval in enumerate((19, 26, 24, 31, 26, 19, 14, 24)):
                at = start + (3.5 + j / 4) * step
                tone = vector(root + interval, .24, 3 if j % 2 else -3)
                place(mix, at, .106 * tone, .2 + .6 * j / 7)
                place(mix, at + .5625, .041 * tone, .8 - .6 * j / 7)
        call = calls[phrase % 4]
        reply = replies[(phrase + phrase // 4) % 4]
        if root == 40:
            reply = (64, 59, 57)
        if phrase >= 12:
            call = call[::-1]
        for i, note in enumerate(call):
            offset = 2 * i if middle else (0, 1, 3)[i]
            place(mix, start + offset * step, .27 * vector(note, 1.22, 7), left)
        if phrase in (3, 11):
            continue
        for i, note in enumerate(reply):
            offset = (4.5, 7.5, 10.5) if middle else (5, 6, 9)
            place(mix, start + offset[i] * step, .22 * vector(note, 1.48, -5), 1 - left)
        if phrase in (4, 5, 6, 13, 14):
            for i, note in enumerate(call):
                place(mix, start + (7 + 2 * i) * step, .12 * vector(note, .86, 12), left)


def warp(note, length, step):
    # Pulse-width modulation and a moving resonant peak locked to the clock.
    t = timeline(length)
    u = t / length
    phase = TAU * pitch(note) * t
    cycle = np.cos(TAU * t / step)
    width = .31 + .17 * np.sin(TAU * (u + .15 * cycle))
    cutoff = 1.4 + 5 * np.exp(-6 * u) + 1.2 * cycle
    wave = np.sin(phase)
    for n in range(2, 10):
        resonance = np.exp(-.5 * ((n - cutoff) / 1.25) ** 2)
        wave += (.12 + resonance) * np.sin(n * np.pi * width) * np.sin(n * phase) / np.sqrt(n)
    return np.tanh(wave) * gate(t, .024, .092) * (.74 + .26 * cycle)


def chronos(note, length):
    # A pitch ribbon slows to a stop, then drops an octave at release.
    t = timeline(length)
    u = t / length
    slide = -5 * np.exp(-22 * t) - 12 * u ** 16
    phase = TAU / RATE * np.cumsum(pitch(note + slide))
    scan = np.sin(TAU * (16 * t - 7 * t * u))
    tone = np.sin(phase + .68 * np.sin(phase + 2.4 * scan))
    return tone * gate(t, .04, .13) * (.71 + .29 * scan)


def timed(mix):
    # A four-pulse clock cycles across 7/8. Every fourth bar the two
    # coincide, triggering a reverse sweep into the next downbeat.
    step = 2 / 7
    t = timeline(.145)
    tick = np.sin(TAU * (220 * t + 21 * (1 - np.exp(-30 * t))))
    tick *= gate(t, .005, .06) * np.exp(-24 * t)
    for bar in range(0, 32, 4):
        reverse = chronos(50, 3 * step)[::-1]
        place(mix, bar * 2 - 3 * step, .115 * reverse, .67)
    for i in range(224):
        if 84 <= i < 112 or 168 <= i < 196:
            continue
        place(mix, step * i, (.19 if i % 4 == 0 else .055) * tick,
              .34 if i % 4 == 0 else .61)
    tune = [
        [(0, 62, 3), (4, 65, 2), (6, 69, 5), (12, 67, 2)],
        [(0, 64, 5), (7, 62, 2), (9, 60, 3)],
        [(0, 57, 2), (2, 60, 2), (4, 62, 6), (11, 65, 3)],
        [(0, 64, 4), (6, 60, 5)],
    ]
    for phrase, root in enumerate((38, 45, 41, 43, 38, 36, 41, 45,
                                   46, 48, 41, 43, 38, 45, 41, 36)):
        start = phrase * 14 * step
        for offset in (0, 7):
            place(mix, start + offset * step, .26 * warp(root, 1.88, step), .46)
            if phrase not in (6, 7, 12, 13):
                for pos, interval in ((2, 12), (4, 7)):
                    place(mix, start + (offset + pos) * step,
                          .16 * warp(root + interval, .37, step), .31)
        for offset, note, duration in tune[phrase % 4]:
            if phrase in (5, 11) and offset > 4:
                break
            when = start + (offset - (1 if phrase >= 12 else 0)) * step
            place(mix, when, .19 * chronos(note, duration * step), .63)
            if 8 <= phrase < 12:
                place(mix, when + 2 * step, .09 * chronos(note - 12, duration * step), .33)


def field(note, length, depth):
    # Detuned plasma pad. The two sidebands move away from the centre
    # frequency and then converge as the field collapses.
    t = timeline(length)
    u = t / length
    phase = TAU * pitch(note) * t
    spread = (1.5 + 6 * depth) * length * np.sin(np.pi * u) ** 2
    carrier = np.sin(phase) + .39 * np.sin(phase * 1.004 + spread)
    carrier += .32 * np.sin(phase * .997 - spread)
    carrier += .24 * np.sin(2 * phase + 2 * np.sin(spread))
    return carrier * np.sin(np.pi * u) ** 1.3


def ion_trail(mix, start, root, direction):
    # Octave-spaced glissandi fade in and out by register. The rising
    # sweeps reverse direction halfway through the loop.
    t = timeline(10)
    sweep = direction * (t / 10 + .038 * np.sin(TAU * t / 10))
    for octave in range(-2, 4):
        note = root + 12 * (octave + sweep)
        phase = TAU / RATE * np.cumsum(pitch(note))
        window = np.exp(-.5 * ((note - 62) / 10) ** 2)
        ring = np.sin(phase + .47 * np.sin(phase * 1.5))
        sound = ring * window * gate(t, 1.2, 1.6)
        place(mix, start, .066 * sound, .23 if octave % 2 else .77)


def interference(mix, start, note, spacing, intervals, sweep):
    # The field recedes as a stray carrier cuts in. Its fragments move
    # across the stereo image, with a missing pulse in the longer bursts.
    duration = sum(spacing) + .42
    t = timeline(duration)
    first = round((start - .12) * RATE)
    mix[first:first + len(t)] *= (1 - .38 * gate(t, .15, .32))[:, None]
    for j, interval in enumerate(intervals):
        if interval is None:
            continue
        length = .28 if j == len(intervals) - 1 else .76 * spacing[j]
        t = timeline(length)
        u = t / length
        phase = TAU / RATE * np.cumsum(pitch(note + interval + sweep * u ** 2))
        signal = np.sin(phase + 1.15 * np.sin(phase * 1.51 + 5 * u))
        signal *= np.sin(np.pi * u) ** .8 * (.76 + .24 * np.cos(TAU * 23 * t))
        pan = .24 + .52 * j / (len(intervals) - 1)
        when = start + sum(spacing[:j])
        place(mix, when, .135 * signal, pan if sweep > 0 else 1 - pan)
        place(mix, when + .31, .032 * signal[::-1], .5)


def materials(mix):
    # Suspended chords drift over a rising and falling ion trail.
    chords = [(40, 59, 66, 67), (36, 55, 62, 64), (43, 59, 62, 69),
              (38, 57, 64, 66), (45, 60, 64, 71), (40, 59, 67, 71),
              (36, 55, 64, 69), (38, 57, 62, 64)]
    for i, (bass, low, mid, high) in enumerate(chords):
        start = 10 * i
        depth = min(i, 8 - i) / 4
        ion_trail(mix, start - 1, bass, 1 if i < 4 else -1)
        place(mix, start - 3.5, .28 * field(bass, 12, 0), .47)
        place(mix, start - 3, .16 * field(low, 4, depth)[::-1], .68)
        place(mix, start - 1, .24 * field(low, 8, depth), .32)
        # Compress the figure into a flutter, leave a gap at the turn,
        # then let the inverted figure stretch back to its opening tempo.
        phrases = [
            [(1.4, mid, 5), (2.1, high, 5), (4.9, low, 5)],
            [(2.8, mid, 4), (4.2, high, 2), (4.9, mid, 1.4), (6.3, low, 3)],
            [(.7, low, 4), (2.1, mid, 3), (4.9, high, 5)],
            [(1.4, mid, 3), (2.1, high, 2), (2.8, mid, 1.4),
             (3.5, high, 1), (3.85, mid, .7), (4.2, low, 2.8)],
            [(2.8, high, 6), (5.6, low, 4)],
            [(1.4, high, 2), (2.1, mid, 3), (2.8, high, 4), (5.6, low, 4)],
            [(.7, high, 4), (3.5, mid, 5), (4.9, low, 5)],
            [(1.4, high, 5), (2.1, mid, 5), (4.9, low, 5)],
        ]
        for j, (offset, note, length) in enumerate(phrases[i]):
            place(mix, start + offset, .16 * field(note, length, depth), .65 - .14 * (j % 3))
            if i in (2, 3, 4, 6) and j < 3:
                place(mix, start + 8.8 - offset * .5,
                      .075 * field(note + 12, 2.6, depth), .3 + .18 * j)

    interference(mix, 8.1, 66, (.24, .15), (0, 7, 0), 5)
    interference(mix, 24.6, 69, (.35, .21, .14, .1), (0, -7, None, -2, -7), -9)
    interference(mix, 39.4, 57, (.11, .13, .17, .24, .36), (0, 12, 7, None, 12, 0), 12)
    interference(mix, 63.2, 64, (.18, .18, .36), (7, 0, None, -9), -5)


def render(score, title, seconds, peak, *, taper=False):
    mix = np.zeros((RATE * seconds, 2))
    score(mix)
    if taper:
        # AAC edge transients on sustained tails can click at the join.
        ramp = np.sin(np.linspace(0, np.pi / 2, RATE // 200))[:, None] ** 2
        mix[:len(ramp)] *= ramp
        mix[-len(ramp):] *= ramp[::-1]
    pcm = np.rint(mix * (peak * 32767 / np.max(np.abs(mix)))).astype("<i2")
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE),
        "-ac", "2", "-i", "pipe:0", "-c:a", "aac", "-b:a", "112k",
        "-movflags", "+faststart", str(OUTPUT / f"{title}.m4a"),
    ], input=pcm.tobytes(), check=True)


if __name__ == "__main__":
    # Percussive hits need extra peak headroom for similar perceived volume.
    render(routing, "five_steps", 60, .38)
    render(feedback, "return_echo", 64, .72, taper=True)
    render(reach, "long_arc", 80, .38)
    render(antennas, "carrier_dust_chorus", 72, .55)
    render(branching, "forked_bough", 72, .45, taper=True)
    render(timed, "borrowed_beat", 64, .45, taper=True)
    render(materials, "annealing", 80, .525, taper=True)
