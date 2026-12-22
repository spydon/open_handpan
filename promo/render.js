// Renders index.html frame by frame in headless Chrome and muxes it with audio.wav.
//   node render.js [fps] [out.mp4]   full video (default 60 fps, open_handpan_promo.mp4)
//   node render.js stills 4.5 19.9   single frames as still_<t>.png
const puppeteer = require('puppeteer-core');
const { spawn, execFileSync } = require('child_process');
const path = require('path');
(async () => {
  const mode = process.argv[2] || '60';
  if (mode !== 'stills') execFileSync('node', [path.join(__dirname, 'sampler.js')], { stdio: 'inherit' });
  const browser = await puppeteer.launch({ executablePath: process.env.CHROME || '/usr/bin/google-chrome', headless: true,
    args: ['--allow-file-access-from-files', '--force-color-profile=srgb', '--hide-scrollbars'] });
  const page = await browser.newPage();
  await page.setViewport({ width: 1920, height: 1080 });
  page.on('console', m => console.log('page:', m.text())); page.on('pageerror', e => console.log('err:', e.message));
  await page.goto('file://' + path.join(__dirname, 'index.html'), { waitUntil: 'networkidle0' });
  await page.evaluate(() => window.ready);
  if (mode === 'stills') {
    for (const t of process.argv.slice(3).map(Number)) {
      await page.evaluate(t => render(t), t);
      await page.screenshot({ path: path.join(__dirname, `still_${t}.png`) });
    }
  } else {
    const fps = Number(mode), n = fps * 30;
    const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(fps), '-i', '-',
      '-i', path.join(__dirname, 'audio.wav'), '-c:v', 'libx264', '-preset', 'slow', '-crf', '17', '-pix_fmt', 'yuv420p',
      '-af', 'highpass=f=90:p=2', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-shortest', path.join(__dirname, process.argv[3] || 'open_handpan_promo.mp4')], { stdio: ['pipe', 'inherit', 'inherit'] });
    for (let i = 0; i < n; i++) {
      await page.evaluate(t => render(t), i / fps);
      const buf = await page.screenshot({ type: 'png' });
      if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
      if (i % 150 === 0) console.log('frame', i, '/', n);
    }
    ff.stdin.end(); await new Promise(r => ff.on('close', r));
  }
  await browser.close();
})();
