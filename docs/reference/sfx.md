# Sound design notes

## The workflow taught in clip 3

The clip shows a creator adding sound to a silent VFX showcase using an AI assistant with a custom
skill. The on-screen steps:

1. **Find a VFX with no sound.** Start from the finished visual.
2. **Run the sound-designer skill on the video.** Its visible checklist:
   1. Check setup and study the video
   2. Interview you about the sound
   3. Write brief and concept
   4. Gather and measure sources
   5. Build recipe, render, measure, fix
   6. Put sound on video and deliver
3. **It interviews you like a sound designer.** Before asking anything it writes a timed breakdown
   of the visuals, in this form: "wings ignite (0.8 s), flaming sword drawn (1.1), slams a fire
   sigil into the ground (2.1), a ring of fire swords rises (3 to 4.8) and shoots skyward (5.0 to
   5.7), she rises in a fire pillar (6.2), cut to the sky ignites (7.0), a sun-portal opens and
   rains burning swords (9 to 14), the sun collapses (15.1 flash) and one giant sword drops into a
   final explosion (15.5), then embers cool." Then four questions, each with a recommended answer:

   | Question | Options shown |
   | --- | --- |
   | What should the sound make people feel overall? | Holy divine wrath (sacred, awe-inspiring and terrifying, choir-like tone plus fire plus steel) / Pure destructive fire (raw inferno, less holy, more fire and metal) / Epic boss showcase (trailer style, maximum punch, cinematic hits and booms) |
   | Which style should it lean toward? | Cinematic game (big, polished, layered, realistic fire and metal with magic sweeteners) / Anime, stylised (snappier, brighter, exaggerated whooshes and sparkles) / Realistic, grounded (mostly real fire, metal and impacts, little magic) |
   | Where will this be used, which sets loudness? | VFX portfolio showcase (loud and polished, about -10 LUFS) / In-game skill (about -16 LUFS, sits under music and other game sounds) / Cinematic, film (about -23 LUFS, lots of dynamic range) |
   | How should the sound treat the voice or music side? | SFX plus a sustained holy choir tone / SFX only (fire, metal, impacts, whooshes) / SFX plus a boss vocal (battle cry at the sword draw and final drop) |

4. **Build from many layers of real recordings.** The result used about 70 layers of real fire,
   steel, stone and wings. A spectrogram of the mix is shown as the check.

What to keep from this:
- **Picture first.** Write the timed beat list from the visual before choosing any sound.
- **Decide four things up front**: emotion, style, loudness target, tonal layer or not.
- **Loudness targets**: about -10 LUFS for a social clip, about -16 LUFS for an in-game skill,
  about -23 LUFS for a film-style cinematic.
- **Layer by material.** Each visual element gets its own real-world source: fire, steel, stone, wings.
- **Measure, then fix.** Render, look at the spectrogram and loudness, adjust.

## Layer recipe for one hit *(inferred from the measurements below and common practice)*

| Layer | Role | Frequency area | Length |
| --- | --- | --- | --- |
| Whoosh | Anticipation, starts before the hit | Mid, sweeping up | 0.15 to 0.4 s |
| Transient | The crack or click at the exact hit frame | Mid to high | Under 0.05 s |
| Body | The material: steel ring, fire burst, stone crack | Low-mid to mid | 0.2 to 0.6 s |
| Sub | Weight, only on big hits | Under 150 Hz | 0.3 to 0.8 s |
| Tail | Embers, debris, reverb | Mid to high, quiet | 0.5 to 2 s |

Small hits use transient and body only. Finishers add whoosh, sub and tail.

## Measured timings in batch 1

Onsets were found by a jump of 6 dB or more between 50 ms windows. "Sub" means most energy under
150 Hz, "mid" means 800 Hz to 3 kHz. I cannot hear the audio, so the character of each sound is
unknown; only time, level and frequency balance are measured. Several clips likely carry music.

**Clip 1 (red katana combo).** Quiet overall. A sub thump at 1.40 s lands about 0.4 s after the
first visual slash at 1.0 s. A mid-heavy hit at 1.95 s matches the start of the punch flurry.
Three hits at 3.20, 3.50 and 3.75 s bracket the finisher at 3.33 s, moving from mid toward sub.

**Clip 2 (sword draw).** Only one cluster stands out: seven evenly spaced mid-range hits 0.15 s
apart from 14.15 to 15.05 s, during the third replay's flurry. That is a rhythmic slash pattern at
400 beats per minute, ending on a lower hit.

**Clip 3 (fire angel).** Sub hits at 21.85 s (sigil slam at 22.0), at 27.25 and 27.60 s (flash at
27.2 and giant sword landing at 27.6). The loudest sub events sit exactly on the three biggest
visual beats. The mean level is the highest of the batch, which fits a dense layered mix.

**Clip 4 (character reveal).** Soft mid-range pulses about every 0.7 s from 0.3 to 3.9 s line up
with the footsteps on water. A strong sub hit at 4.60 s lands on the wide reveal of the giant figure.

**Clip 5 (dual blades).** The densest: 25 onsets in 13 s. Most are low-mid whooshes and steps,
0.2 to 0.4 s apart during combos. Sub hits at 2.00, 7.30, 7.70, 10.70 and 11.50 s mark landings
and heavy strikes. A hit with strong highs at 3.70 s suggests a metallic ring.

**Clip 6 (purple ultimate).** Sub hits at 0.05 s (opening flash), 2.05 s (sword raised), 7.25 s
(end of the slash storm, just before the cut to black) and 10.25 s (pillar reveal). A low-mid
onset at 5.95 s starts the storm. Four big moments, four sub hits, long gaps between.

Lessons from the numbers:
- Big visual beats get a **sub hit on the same frame or up to 0.1 s after**.
- Flurries are **rhythmic**: evenly spaced hits 0.15 to 0.3 s apart.
- Reveals get a **single low hit** after a quiet lead-in.
- Footsteps and small moves stay **mid-range and 10 to 15 dB quieter** than hits.

## Applying this to The Seven Crowns

Audio currently lives in `h_ui.js` and is synthesised with the Web Audio API.

- Give each skill a beat list (time, visual event, sound layers) stored as data next to the skill.
- In-game skills target about -16 LUFS so the narrator voice and music stay clear.
- Synth fallback per layer: filtered noise sweep for whoosh, short noise burst for transient,
  pitched sine drop from 120 to 40 Hz for sub, band-passed noise with a slow fade for tails.
- Recorded samples must be CC0 or licensed for commercial game use and listed in `ASSETS.md`.
  Freesound CC0 uploads, Sonniss GDC bundles and Kenney audio packs are candidates to check.
- Per element, pick a material palette once: fire uses flame and crackle, water uses splash and
  bubble, earth uses stone and gravel, and so on, so abilities of one element sound related.
- Keep sub layers off on phone speakers in Performance mode; they cannot reproduce them and the
  energy only causes distortion.

---

# Batch 2 additions

## Measured timings in batch 2

Same method and limits as batch 1. Most batch 2 clips have music laid over them by the uploader
(clip 15 has a song with lyrics), so sub hits often follow the music's beat, not the effect.

**Clip 7 (effect sampler).** Sub hits at 0.20, 3.10, 3.95, 6.55, 7.70, 10.30, 12.30 and 13.15 s.
Effects change at about 0, 3.5, 8.5, 10.5 and 13 s, so most section changes sit within 0.4 s of a
sub hit: the creator cut the showcase to the beat.

**Clip 8 (teleport).** One very strong sub hit at 12.25 s on the final teleport flash; the rest is
quiet. One big hit for the one big moment.

**Clip 11 (sword skill).** Fifteen low-mid onsets 0.4 to 0.55 s apart from 1.85 to 8.10 s (steps
or a steady pulse), then a sub hit at 8.65 s and the loudest sub hit at 11.55 s.

**Clip 12 (game-over screen).** Sub hits at 3.30, 4.25 and 4.55 s during the launch and fall. One
quiet, almost purely high-frequency sound at 16.95 s as the RETRY lid opens: **UI sounds live in
the highs, 15 dB under combat.** A strong sub hit at 19.75 s on the zoom transition.

**Clip 14 (fire katana).** No sub at all until 3.15 s. Onsets at 0.05 (low-mid), 0.80 (mid), 2.00
(mostly highs) and 2.70 s. Fire and blade sounds sit in the mids and highs, which fits crackle
and steel.

**Clip 16 (relic).** Three isolated sub hits at 4.60, 12.00 and 17.50 s, each louder than the last.

Added lessons:
- **Cut showcases to the beat** of the music; change effect on the downbeat.
- **UI feedback is short and high**: clicks, lid opens and hovers above 3 kHz, quiet.
- **Escalate**: when a sequence has three big hits, each should be louder than the one before.

## Note on AI-made sound

Nothing in batch 2 teaches sound design. The clip 3 workflow from batch 1 stays the reference.
