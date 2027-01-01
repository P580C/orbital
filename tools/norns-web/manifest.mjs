// The files.json the page loads: the script's name, its main file, where its
// other files are served from (root), the source of every .lua file, and the
// script's optional norns-web.json (about: a title, subtitle, intro, links and
// footer for the page). skip: absolute paths to leave out, such as build.mjs's out dir when it
// sits inside the script (a Pages workflow's _site), which holds norns-web's own norns.lua.
import fs from "node:fs";
import path from "node:path";

const SKIP = new Set([".git", "node_modules", "tools", "dist", "test"]);

export function manifest(scriptDir, root, skip = []) {
  const skipped = new Set(skip.map(p => path.resolve(p)));
  const name = path.basename(scriptDir);
  const files = {};
  const walk = dir => {
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
      if (e.name.startsWith(".") || SKIP.has(e.name)) continue;
      const full = path.join(dir, e.name);
      if (skipped.has(full)) continue;
      if (e.isDirectory()) walk(full);
      else if (e.name.endsWith(".lua")) files[path.relative(scriptDir, full).split(path.sep).join("/")] = fs.readFileSync(full, "utf8");
    }
  };
  walk(scriptDir);
  const main = `${name}.lua`;
  if (!files[main]) throw new Error(`no ${main} in ${scriptDir}`);
  const aboutFile = path.join(scriptDir, "norns-web.json");
  const about = fs.existsSync(aboutFile) ? JSON.parse(fs.readFileSync(aboutFile, "utf8")) : null;
  return { name, main, root, files, about };
}

// orbital's addition to norns-web: the script's own look for the page. norns-web.json's "css" replaces
// the page's stylesheet (and its web fonts), and "js" runs after norns-web.js; both are inlined, so
// norns-web's own look never flashes.
export function skin(page, scriptDir) {
  const aboutFile = path.join(scriptDir, "norns-web.json");
  const about = fs.existsSync(aboutFile) ? JSON.parse(fs.readFileSync(aboutFile, "utf8")) : {};
  const read = (f) => fs.readFileSync(path.join(scriptDir, f), "utf8");
  if (about.css) {
    page = page.replace(/<link[^>]*fonts\.(googleapis|gstatic)\.com[^>]*>\s*/g, "")
      .replace(/<style>[\s\S]*?<\/style>/, () => `<style>\n${read(about.css)}</style>`);
  }
  if (about.js) page = page.replace("</body>", () => `<script>\n${read(about.js)}</script>\n</body>`);
  return page;
}
