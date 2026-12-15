const fs = require("fs");
const path = require("path");

const CELL = 32;
const CELLS = 4;
const SAMPLES = 4;
const THIN = 2;
const THICK = 4;

function triangle(x, y) {
  return x + y >= CELL ? 1 : 0;
}

function line(width) {
  return (x, y) => (Math.abs(x + y - CELL) / Math.SQRT2 <= width / 2 ? 1 : 0);
}

const shapes = [triangle, line(THIN), line(THICK), () => 0];
const width = CELL * CELLS;
const header = Buffer.from([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, width & 255, width >> 8, CELL, 0, 32, 40]);
const pixels = Buffer.alloc(width * CELL * 4);
shapes.forEach((shape, slot) => {
  for (let y = 0; y < CELL; y++) {
    for (let x = 0; x < CELL; x++) {
      let hit = 0;
      for (let sy = 0; sy < SAMPLES; sy++) {
        for (let sx = 0; sx < SAMPLES; sx++) hit += shape(x + (sx + 0.5) / SAMPLES, y + (sy + 0.5) / SAMPLES);
      }
      const i = (y * width + slot * CELL + x) * 4;
      pixels[i] = 255;
      pixels[i + 1] = 255;
      pixels[i + 2] = 255;
      pixels[i + 3] = Math.round((255 * hit) / (SAMPLES * SAMPLES));
    }
  }
});
fs.writeFileSync(path.join(__dirname, "..", "media", "cut.tga"), Buffer.concat([header, pixels]));
