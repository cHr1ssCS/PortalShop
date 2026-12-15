const fs = require("fs");
const path = require("path");

const root = path.join(__dirname, "..");
const KEEP = 10;
const TARGET = path.join(root, "Domain", "Changelog.lua");

function plain(text) {
  return text
    .replace(/\[([^\]]*)\]\([^)]*\)/g, "$1")
    .replace(/\*\*([^*]*)\*\*/g, "$1")
    .replace(/`([^`]*)`/g, "$1")
    .replace(/\s+/g, " ")
    .trim();
}

const SENTENCE_END = /[.!](?=\s+["'(/A-Z])/;

function split(text) {
  const colon = text.indexOf(": ");
  const stop = text.search(SENTENCE_END);
  const atColon = colon > 0 && (stop < 0 || colon < stop);
  if (!atColon && stop < 0) return { title: text.replace(/[.!]$/, ""), text: "" };
  const cut = atColon ? colon : stop;
  const rest = text.slice(cut + 1).trim();
  return { title: text.slice(0, cut), text: rest.charAt(0).toUpperCase() + rest.slice(1) };
}

function parse(markdown) {
  const versions = [];
  let current, item;
  for (const line of markdown.split(/\r?\n/)) {
    const head = line.match(/^## (.+)$/);
    if (head) {
      current = { version: head[1].trim(), items: [] };
      versions.push(current);
      item = null;
    } else if (current && /^- /.test(line)) {
      item = [line.slice(2)];
      current.items.push(item);
    } else if (current && item && /^\s+\S/.test(line)) {
      item.push(line);
    } else if (line.trim() === "") {
      item = null;
    }
  }
  return versions
    .map((entry) => ({ version: entry.version, items: entry.items.map((parts) => split(plain(parts.join(" ")))) }))
    .filter((entry) => entry.items.length > 0);
}

function quote(text) {
  return '"' + text.replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"';
}

function build() {
  const versions = parse(fs.readFileSync(path.join(root, "CHANGELOG.md"), "utf8")).slice(0, KEEP);
  const lines = ["local _, ns = ...", "", "ns.Changelog = {"];
  for (const entry of versions) {
    lines.push("  {", `    version = ${quote(entry.version)},`, "    items = {");
    for (const item of entry.items) {
      lines.push(`      { title = ${quote(item.title)}, text = ${quote(item.text)} },`);
    }
    lines.push("    },", "  },");
  }
  lines.push("}", "");
  return lines.join("\n");
}

function current() {
  return fs.existsSync(TARGET) ? fs.readFileSync(TARGET, "utf8").replace(/\r\n/g, "\n") : "";
}

module.exports = { build, current, split, TARGET };

if (require.main === module) {
  if (process.argv.includes("--check")) {
    if (build() !== current()) {
      console.log("Domain/Changelog.lua is out of date, run: node tools/changelog.js");
      process.exit(1);
    }
  } else {
    fs.writeFileSync(TARGET, build());
    console.log("wrote " + path.relative(root, TARGET));
  }
}
