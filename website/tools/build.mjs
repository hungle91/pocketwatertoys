// Generates index.html, privacy/, terms/, legal/, sitemap.xml and robots.txt. Run: node website/tools/build.mjs
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const site = "https://pocketwatertoys.xocami.com";
const name = "Pocket Water Toys";
const locales = ["en", "vi"];
const docs = ["privacy", "terms"];

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const read = (path) => readFileSync(join(root, path), "utf8").replace(/\r\n/g, "\n");
const write = (path, text) => {
  if (text.includes("\u2014")) throw new Error(`${path} contains an em dash`);
  mkdirSync(dirname(join(root, path)), { recursive: true });
  writeFileSync(join(root, path), text);
};
const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

const inline = (s) =>
  esc(s)
    .replace(/\*\*(.+?)\*\*/g, "<strong>$1</strong>")
    .replace(/https?:\/\/[^\s<]*[^\s<.,;:)]/g, '<a href="$&">$&</a>')
    .replace(/support@xocami\.com/g, '<a href="mailto:$&">$&</a>');

// Covers what docs/legal uses: headings, "-" lists, tables, bold, bare URLs, one line per paragraph.
function md(src) {
  const out = [];
  let list = false;
  let head = null;
  const close = () => {
    if (list) out.push("</ul>");
    if (head) out.push("</tbody></table>");
    list = false;
    head = null;
  };
  for (const line of src.split("\n")) {
    const heading = line.match(/^(#{1,3}) (.*)/);
    if (!line.trim()) close();
    else if (heading) {
      close();
      out.push(`<h${heading[1].length}>${inline(heading[2])}</h${heading[1].length}>`);
    } else if (line.startsWith("- ")) {
      if (!list) {
        close();
        out.push("<ul>");
        list = true;
      }
      out.push(`<li>${inline(line.slice(2))}</li>`);
    } else if (line.startsWith("|")) {
      const cells = line.trim().slice(1, -1).split("|").map((c) => c.trim());
      if (!head) {
        close();
        head = cells;
        out.push(`<table><thead><tr>${cells.map((c) => `<th scope="col">${inline(c)}</th>`).join("")}</tr></thead><tbody>`);
      } else if (!cells.every((c) => /^:?-+:?$/.test(c))) {
        out.push(`<tr>${cells.map((c, i) => `<td data-label="${esc(head[i])}">${inline(c)}</td>`).join("")}</tr>`);
      }
    } else {
      close();
      out.push(`<p>${inline(line)}</p>`);
    }
  }
  close();
  return out.join("\n") + "\n";
}

const strings = Object.fromEntries(locales.map((l) => [l, JSON.parse(read(`content/${l}.json`))]));
const en = strings.en;
for (const l of locales) {
  if (Object.keys(strings[l]).join() !== Object.keys(en).join()) throw new Error(`content/${l}.json and content/en.json have different keys`);
}

const legal = {};
for (const doc of docs) {
  for (const l of locales) {
    const src = read(`../docs/legal/${doc}/${l}.md`);
    if (src.includes("[[OWNER")) throw new Error(`docs/legal/${doc}/${l}.md still has an [[OWNER]] placeholder`);
    legal[`${doc}.${l}`] = md(src);
  }
}

function page(id, path, title, desc, main) {
  const values = { PAGE: id, URL: `${site}/${path}`, TITLE: esc(title), DESC: esc(desc), MAIN: main };
  const html = read("src/page.src.html")
    .replace(/{{(\w+)}}/g, (_, key) => values[key])
    .replace(/data-i18n="(\w+)"([^>]*)>/g, (tag, key) => {
      if (!(key in en)) throw new Error(`content/en.json has no "${key}"`);
      return tag + esc(en[key]);
    });
  write(`${path}index.html`, html);
}

for (const [key, html] of Object.entries(legal)) write(`legal/${key}.html`, html);
page("home", "", name, en.tagline, read("src/home.src.html").trim());
for (const doc of docs) {
  const title = `${en[doc]} - ${name}`;
  page(doc, `${doc}/`, title, title, `<article id="doc">\n${legal[`${doc}.en`]}</article>`);
}

const urls = ["", ...docs.map((d) => `${d}/`)].map((p) => `  <url><loc>${site}/${p}</loc></url>`);
write("sitemap.xml", `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls.join("\n")}\n</urlset>\n`);
write("robots.txt", `User-agent: *\nAllow: /\nSitemap: ${site}/sitemap.xml\n`);
console.log("built", docs.length, "documents in", locales.length, "languages");
