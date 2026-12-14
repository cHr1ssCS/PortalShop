const fs = require("fs");
const path = require("path");

const CELL = 32;
const GRID = 24;
const STROKE = 2.2;
const SLOTS = 16;
const SCALE = CELL / GRID;

function arc(cx, cy, r, from, to, steps = 48) {
  const points = [];
  for (let i = 0; i <= steps; i++) {
    const a = (from + (to - from) * i / steps) * Math.PI / 180;
    points.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]);
  }
  return points;
}

function droplet() {
  const cx = 12;
  const cy = 14.6;
  const r = 5.8;
  const tip = [12, 3.4];
  const side = 90 - Math.asin(r / (cy - tip[1])) * 180 / Math.PI;
  return [[tip, ...arc(cx, cy, r, -90 + side, 270 - side), tip]];
}

function gear() {
  const points = [];
  const outer = 9.4;
  const root = 7;
  for (let i = 0; i < 8; i++) {
    const a = i * 45;
    points.push(...arc(12, 12, root, a - 32, a - 13, 6));
    points.push(...arc(12, 12, outer, a - 8, a + 8, 4));
  }
  points.push(points[0]);
  return [points, arc(12, 12, 3.2, 0, 360)];
}

const ICONS = [
  gear(),
  [[[5, 20], [5, 11]], [[12, 20], [12, 5]], [[19, 20], [19, 13]]],
  [[[4, 9], [5.5, 4], [18.5, 4], [20, 9]], [[4, 9], [20, 9], [20, 20], [4, 20], [4, 9]], [[9, 20], [9, 14], [15, 14], [15, 20]]],
  [[[4, 5], [20, 5], [20, 16], [9, 16], [4, 20], [4, 5]]],
  [[[4, 10], [4, 14], [7, 14], [14, 19], [14, 5], [7, 10], [4, 10]], arc(15.354, 12, 4, -48.6, 48.6, 16)],
  [[[5, 6], [19, 6]], [[5, 12], [19, 12]], [[5, 18], [14, 18]]],
  [arc(12, 12, 8, 0, 360), [[6.5, 17.5], [17.5, 6.5]]],
  droplet(),
  [[[4, 5], [20, 5], [14, 12], [14, 19], [10, 17], [10, 12], [4, 5]]],
];

function segmentDistance(px, py, ax, ay, bx, by) {
  const dx = bx - ax;
  const dy = by - ay;
  const length = dx * dx + dy * dy;
  const t = length === 0 ? 0 : Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / length));
  const x = ax + t * dx - px;
  const y = ay + t * dy - py;
  return Math.sqrt(x * x + y * y);
}

function coverage(lines, px, py) {
  let best = Infinity;
  for (const line of lines) {
    for (let i = 1; i < line.length; i++) {
      const [ax, ay] = line[i - 1];
      const [bx, by] = line[i];
      best = Math.min(best, segmentDistance(px, py, ax * SCALE, ay * SCALE, bx * SCALE, by * SCALE));
    }
  }
  return Math.max(0, Math.min(1, STROKE * SCALE / 2 + 0.5 - best));
}

const width = CELL * SLOTS;
const header = Buffer.from([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, width & 255, width >> 8, CELL, 0, 32, 40]);
const pixels = Buffer.alloc(width * CELL * 4);
ICONS.forEach((lines, slot) => {
  for (let y = 0; y < CELL; y++) {
    for (let x = 0; x < CELL; x++) {
      const i = (y * width + slot * CELL + x) * 4;
      pixels[i] = 255;
      pixels[i + 1] = 255;
      pixels[i + 2] = 255;
      pixels[i + 3] = Math.round(255 * coverage(lines, x + 0.5, y + 0.5));
    }
  }
});
fs.writeFileSync(path.join(__dirname, "..", "media", "icons.tga"), Buffer.concat([header, pixels]));
