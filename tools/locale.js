const fs = require("fs");
const path = require("path");

const root = path.join(__dirname, "..");
const DYNAMIC = [
  "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
  "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November",
  "December",
  "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull",
];

const toc = fs.readFileSync(path.join(root, "PortalShop.toc"), "utf8");
const files = toc.split(/\r?\n/)
  .map((line) => line.trim().replace(/\\/g, "/"))
  .filter((line) => line.endsWith(".lua") && !line.startsWith("Libs/") && !line.startsWith("Locales/"));

const keys = [];
const seen = new Set();
const add = (key) => {
  if (seen.has(key)) return;
  seen.add(key);
  keys.push(key);
};
for (const file of files) {
  const source = fs.readFileSync(path.join(root, file), "utf8");
  for (const match of source.matchAll(/\bL\["((?:[^"\\]|\\.)*)"\]/g)) add(match[1]);
}
DYNAMIC.forEach((key) => add(key.replace(/"/g, '\\"')));

const lines = [
  "local ADDON = ...",
  "",
  'local L = LibStub("AceLocale-3.0"):NewLocale(ADDON, "enUS", true)',
  "if not L then return end",
  "",
  ...keys.map((key) => `L["${key}"] = true`),
  "",
];
const target = path.join(root, "Locales", "enUS.lua");
fs.mkdirSync(path.dirname(target), { recursive: true });
fs.writeFileSync(target, lines.join("\n"));
console.log(`${keys.length} strings written to Locales/enUS.lua`);
