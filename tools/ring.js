const fs = require("fs");
const path = require("path");

const SIZE = 128;
const SAMPLES = 4;
const SHOWN = 104;
const SCALE = SIZE / SHOWN;
const CENTER = SIZE / 2;
const RING_OUTER = 44 * SCALE;
const RING_INNER = 38.5 * SCALE;
const DOTS = 48;
const DOT_RADIUS = 49.5 * SCALE;
const DOT_SIZE = 1.5 * SCALE;

function ring(x, y) {
  const distance = Math.hypot(x - CENTER, y - CENTER);
  return distance <= RING_OUTER && distance >= RING_INNER ? 1 : 0;
}

const centers = [];
for (let i = 0; i < DOTS; i++) {
  const angle = (i / DOTS) * 2 * Math.PI;
  centers.push([CENTER + Math.cos(angle) * DOT_RADIUS, CENTER + Math.sin(angle) * DOT_RADIUS]);
}

function dots(x, y) {
  return centers.some(([cx, cy]) => Math.hypot(x - cx, y - cy) <= DOT_SIZE) ? 1 : 0;
}

function write(name, shape) {
  const header = Buffer.from([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, SIZE & 255, SIZE >> 8, SIZE & 255, SIZE >> 8, 32, 40]);
  const pixels = Buffer.alloc(SIZE * SIZE * 4);
  for (let y = 0; y < SIZE; y++) {
    for (let x = 0; x < SIZE; x++) {
      let hit = 0;
      for (let sy = 0; sy < SAMPLES; sy++) {
        for (let sx = 0; sx < SAMPLES; sx++) hit += shape(x + (sx + 0.5) / SAMPLES, y + (sy + 0.5) / SAMPLES);
      }
      const i = (y * SIZE + x) * 4;
      pixels[i] = 255;
      pixels[i + 1] = 255;
      pixels[i + 2] = 255;
      pixels[i + 3] = Math.round((255 * hit) / (SAMPLES * SAMPLES));
    }
  }
  fs.writeFileSync(path.join(__dirname, "..", "media", name + ".tga"), Buffer.concat([header, pixels]));
}

write("ring", ring);
write("dots", dots);
