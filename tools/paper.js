const fs = require("fs");
const path = require("path");

const SAMPLES = 4;
const TOOTH_WIDTH = 32;
const TOOTH_HEIGHT = 16;
const DASH_WIDTH = 8;
const DASH_HEIGHT = 2;
const DASH_ON = 4;

function tooth(x, y) {
  const reach = 1 - (y - 1) / (TOOTH_HEIGHT - 1);
  return y <= 1 || Math.abs(x - TOOTH_WIDTH / 2) / (TOOTH_WIDTH / 2) <= reach ? 1 : 0;
}

function dash(x) {
  return x < DASH_ON ? 1 : 0;
}

function write(name, width, height, shape) {
  const size = [width & 255, width >> 8, height & 255, height >> 8];
  const header = Buffer.from([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, ...size, 32, 40]);
  const pixels = Buffer.alloc(width * height * 4);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      let hit = 0;
      for (let sy = 0; sy < SAMPLES; sy++) {
        for (let sx = 0; sx < SAMPLES; sx++) hit += shape(x + (sx + 0.5) / SAMPLES, y + (sy + 0.5) / SAMPLES);
      }
      const i = (y * width + x) * 4;
      pixels[i] = 255;
      pixels[i + 1] = 255;
      pixels[i + 2] = 255;
      pixels[i + 3] = Math.round((255 * hit) / (SAMPLES * SAMPLES));
    }
  }
  fs.writeFileSync(path.join(__dirname, "..", "media", name + ".tga"), Buffer.concat([header, pixels]));
}

write("teeth", TOOTH_WIDTH, TOOTH_HEIGHT, tooth);
write("dash", DASH_WIDTH, DASH_HEIGHT, dash);
