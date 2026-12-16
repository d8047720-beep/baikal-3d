# Иней на рельсах / Frost on the Rail

Original 54-second instrumental composed and synthesized for the Death Train title screen. Low analog-style D minor tones, four slowly changing harmony beds, a sparse felt-metal motif, and quiet filtered air. No samples, sound libraries, outside recordings, remakes, or third-party musical material.

- Master: `menu_score.wav`, stereo PCM16, 44.1 kHz.
- Loop the whole file: frames `0` through `2,381,400` (exclusive endpoint). Start only in the main menu; allow a short volume fade on first entry and when leaving the menu. Use the existing music/global volume and mute controls.
- `generate_menu_score.py` reproduces the mix using Python 3 standard library only. Run `python generate_menu_score.py` from anywhere; output lands beside the generator.
- `menu_score_stats.json` reports measured peak, RMS, PCM boundary step, and mono fold-down.

- menu_train.wav is an original synthesized 12-second rolling rail loop with midrange wheel joints; no recordings or outside samples.
