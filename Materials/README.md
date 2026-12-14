# MPD experimental materials — provisional public standalone adaptations

## Running the programs

1. Extract the ZIP, keeping the entire `Materials/` folder intact. The supplied jsPsych 7.2.1 core, seven plugins and both original stylesheets are included in `_shared/`. No dependency installation is needed.
2. From the directory containing `Materials`, run `python3 -m http.server 8000 --bind 127.0.0.1` and visit `http://127.0.0.1:8000/Materials/` in a desktop browser. Use `index.html` to choose a task/list. Opening the individual HTML locally may also work, but a local server is preferred for image preloading.
3. The programs do not require access to the original experiment server. All runtime dependencies and stimuli are local. No data are sent to the local HTTP server by the task code.

## Task specifications

| Task | Public entry point | Preserved design |
|---|---|---|
| Study A | `StudyA/1_exp1_metaphor_production_v0.3_public.html` | 3 practice trials and 30 randomized main trials per list; lists A–L; 2–5 nouns, focus durations |
| Study B | `StudyB/2_exp2_metaphor_aptness_v0.7_public.html` | 36 groups; 5,817 total stimuli; four 2-point practice ratings, four 7-point practice ratings; randomized main ratings, up to 50 per page; original row-flattening for optional CSV |
| FA | `StudyC/Figural_Analogies/mpd_exp3_2_fa_v0.1_public.html` | 3 practice items with feedback, 11 main items, fixed order, eight options per item |
| Animal fluency | `StudyC/Animal_fluency/mpd_exp3_3_animal_retrieval_v0.1_public.html` | 60 s; original katakana input conversion |
| Occupation fluency | `StudyC/Occupation_fluency/mpd_exp3_4_job_retrieval_v0.1_public.html` | 60 s; original free text input |
| SST | `StudyC/SST/mpd_exp3_5_sst_v0.1_public.html` | 20 embedded word pairs, fixed order, original response instructions |

Study A defaults to list A; use `?part_condition=B` (A–L) to choose a list. Study B defaults to group 1; use `?CondGID=2` (1–36) to choose a group. `?CondGID=999` preserves the original short debug stimulus selection (10 items from group 1); it is not the full procedure. No participant ID is accepted or forwarded.
