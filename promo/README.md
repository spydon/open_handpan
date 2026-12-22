# Promo video

`open_handpan_promo.mp4` is a 30 s, 1920×1080, 60 fps promo for Open Handpan.

- `index.html` draws the video: a `render(t)` function sets every frame from
  the time `t`. Open it in a browser to watch it loop live.
- `score.js` is the groove (80 BPM, D Kurd). The visuals and the audio both
  read it, so ripples, waves, chips and stars land on the notes.
- `samples/` holds real strikes of a D Kurd (one or two per note, plus taks),
  noise-reduced and cut at the onset.
- `sampler.js` builds `audio.wav` from the score and samples.
- `render.js` renders the frames in headless Chrome and muxes them with the
  audio through ffmpeg.

## Rebuild

Needs Node, ffmpeg and Google Chrome (set `CHROME` to use another binary).

```sh
cd promo
npm install
npm run render                 # about 15 minutes at 60 fps
node render.js stills 4.5 19.9 # single frames, for checking a change quickly
```

Images come from `../assets/icon/handpan.png` and `../screenshots/images/`,
so new Play Store screenshots show up in the next render.
