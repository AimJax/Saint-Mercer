# Saint Mercer — Procedural Gunshot Audio Production Ticket

## Objective
Generate original, cinematic, tactile game gunshot sound assets for our fictional 9mm pistol and heavy revolver. The existing recordings are rejected: they sound like claps, are perceived as quiet even at high Roblox gain, and the revolver has a distracting separate "DOOP" instead of a coherent explosive BANG. We want a convincing game sound, not an acoustic reproduction of any specific firearm. Prioritize subjective quality and immediate attack. Tonight's target is a playable PvP session; deliver usable audition candidates first.

## Non-negotiable environment restrictions
Roblox Studio is already open. Do not launch another instance, close/restart Studio, terminate its processes, open another place, modify the current place, or publish/upload anything. Do not touch gameplay scripts, GitHub gameplay code, existing animations, weapon mechanics, or existing project assets. Work entirely offline in a separate output directory. Read-only repository inspection is allowed. Do not commit changes unless explicitly requested. Do not acquire paid assets or use copyrighted game audio.

## Output location
G:\Roblox\Projects\SaintMercer\WeaponAudio
Use Python with NumPy/SciPy or other available local DSP tools. Preserve a reproducible generator with deterministic seeds, parameters and documentation. Do not require cloud services or a new Studio instance.

## Sound direction
- 9mm: crisp, forceful, compact BANG, immediate broadband attack and audible midrange body; short natural decay.
- Heavy revolver: a larger, more commanding BANG with a substantial integrated body, not merely louder or bassier. No separate low-frequency thud, sub-bass wobble, delayed pop, hollow clap, laser, tonal beep, or cartoon explosion.
- Both should remain recognizable at low listening volume and on small speakers. A strong transient plus sustained audible midrange energy matters more than peak amplitude alone.
- No leading silence, artificial stereo imbalance, baked room echo, environmental reverberation, long tails, music, or voices. Environmental acoustics will be implemented separately.
- General cinematic third-person game quality is the reference; do not copy or extract audio from GTA or other games.
- Preserve a coherent single report: all synthesized layers should fuse perceptually into one event. Keep secondary mechanical textures subtle or omit them if they distract.
- Avoid excessive limiting, clipping, high-frequency harshness and inaudible sub-bass. Do not confuse increased gain with better sound design.

## Production workflow
1. Generate multiple candidate timbres per weapon using original synthetic noise textures, transient/envelope shaping, filtering, layered broadband body and controlled short decay. Experiment with several approaches rather than merely pitching or amplifying one base.
2. Create at least five distinct audition-ready candidates per weapon. Choose and clearly label one recommended candidate for each, but do not claim subjective approval.
3. Generate a second set of five subtle consistent variations per weapon if the selected design is sufficiently coherent; otherwise prioritize the ten audition candidates and document that variants await selection.
4. Export mono PCM WAV, 48 kHz, 16-bit or 24-bit, clean onset, natural ending, no DC offset, no clipped samples, peak headroom around -1 to -2 dBFS (true-peak check where feasible). Aim for short assets, roughly 0.15–0.55 s, allowing a longer natural decay if needed. No arbitrary padding.
5. Use waveform, spectrogram, short-window RMS/crest factor and band-energy comparisons to identify weak attacks, disconnected low-frequency components and unusually quiet candidates. Inspect first 50 ms and decay separately. Compare perceived-level proxies over the active report, not silence-padded whole-file averages. Check mono compatibility, clicks, peak/true peak and spectral balance. If playback is available locally, audition without changing system volume or interrupting Studio; otherwise explicitly state that auditory approval remains pending.
6. Provide a level-matched audition reel with labeled sequence in a companion text file, reasonable gaps between candidates and conservative playback level; individual files must retain production mastering. Avoid sudden hazardous level jumps.
7. Deliver the recommended pair early in the output folder and keep all alternatives. Do not endlessly optimize metrics at the expense of audible quality.

## Roblox integration context
Current local shooter playback is immediate and uses a preloaded sound pool; remote players hear server-confirmed spatial sounds. Current provisional volume/EQ values are extreme because the old source is poor. New sounds should work at a sensible gain without relying on extreme bass boost or maximum volume. Recommend initial neutral EQ and conservative local/spatial gains for subsequent integration; do not edit scripts. Our approved recoil, animation, smoke, muzzle flash and bullet trail systems must remain untouched.

## Deliverables
- Recommended/SM_9mm_Gunshot.wav
- Recommended/SM_HeavyRevolver_Gunshot.wav
- Candidates/ (five distinct candidates per weapon, named clearly)
- Variations/ (if completed, five subtle variants per weapon)
- Audition.wav and AuditionOrder.md
- generate_audio.py and any required local dependency instructions
- AudioProductionReport.md with methodology, exact files, candidate differences, suggested Roblox starting mix, limitations and explicit subjective approval status
- validation.json with measured duration, peak, clipping count, onset, active RMS, DC and spectral metrics for each exported candidate
- Optional waveform/spectrogram review sheet

## Acceptance
No clap-like weak report, no separate DOOP, no obvious synthetic tonal ringing, no leading delay, no baked echo. These are perceptual acceptance criteria requiring my listening test, not claims you can establish from metrics alone. Be honest about what was actually checked. Finish with exact local paths and instructions to audition the recommended pair, then alternatives. Do not launch Studio or publish anything.
