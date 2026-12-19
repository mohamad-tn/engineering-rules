#!/usr/bin/env node
// Safe, bounded rendering of untrusted repository paths and tool output in Markdown.
const mode = process.argv[2] ?? "";
const input = await new Promise((resolve, reject) => {
  let data = "";
  let size = 0;
  let truncated = false;
  process.stdin.setEncoding("utf8");
  process.stdin.on("data", (chunk) => {
    if (size < 100000) {
      const part = chunk.slice(0, 100000 - size);
      data += part;
      size += part.length;
      if (part.length < chunk.length) truncated = true;
    } else truncated = true;
  });
  process.stdin.on("end", () => resolve(data + (truncated ? "\n[input truncated]" : "")));
  process.stdin.on("error", reject);
});

const stripUnsafe = (value) => value
  .replace(/[\u0000-\u001f\u007f-\u009f\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]/gu, "")
  .normalize("NFC");
const stripUnsafeBlock = (value) => value
  .replace(/[\u0000-\u0009\u000b-\u001f\u007f-\u009f\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]/gu, "")
  .normalize("NFC");
const clip = (value, limit) => {
  const chars = [...value];
  return chars.length <= limit ? value : `${chars.slice(0, limit).join("")}… [truncated]`;
};
const escapeCell = (value, limit = 512) => clip(stripUnsafe(clip(value, limit)).replace(/[&<>|\\`*_{}\[\]()#+.!~-]/gu, (ch) => {
  const entities = {"&": "&amp;", "<": "&lt;", ">": "&gt;", "|": "&#124;", "\\": "&#92;", "`": "&#96;", "*": "&#42;", "_": "&#95;", "{": "&#123;", "}": "&#125;", "[": "&#91;", "]": "&#93;", "(": "&#40;", ")": "&#41;", "#": "&#35;", "+": "&#43;", ".": "&#46;", "!": "&#33;", "~": "&#126;", "-": "&#45;"};
  return entities[ch];
}), limit * 8);

if (mode === "cell") {
  process.stdout.write(escapeCell(input, Number(process.argv[3]) || 512));
} else if (mode === "block") {
  const lines = stripUnsafeBlock(input).replace(/\t/gu, " ").split("\n");
  const limited = lines.slice(-40).map((line) => clip(line, 500));
  let output = limited.join("\n").replace(/`/gu, "ˋ");
  if (lines.length > 40) output = `[earlier output omitted]\n${output}`;
  output = clip(output, 8000);
  process.stdout.write(output);
} else if (mode === "stack-report") {
  const required = (process.argv[3] ?? "required gates");
  const rows = input.split("\n").filter(Boolean).slice(0, 100);
  const results = [];
  const missing = [];
  for (const line of rows) {
    const fields = line.split("\t");
    if (fields[0] === "REQUIRED") {
      const [, engine = "", project = "", gate = "", reason = ""] = fields;
      missing.push(`- ${escapeCell(engine, 64)} ${escapeCell(project, 256)}: ${escapeCell(gate, 64)} (${escapeCell(reason, 512)})`);
    } else {
      const [engine = "", project = "", gate = "", status = "", detail = ""] = fields;
      results.push(`| ${escapeCell(engine, 64)} | ${escapeCell(project, 256)} | ${escapeCell(gate, 64)} | ${escapeCell(status === "NOTRUN" ? "NOT RUN" : status, 32)} | ${escapeCell(detail, 512)} |`);
    }
  }
  let output = "### Stack gates\n\n| Stack | Project | Gate | Result | Detail |\n|---|---|---|---|---|\n" + results.join("\n") + "\n";
  if (missing.length) output += `\nRequired gates that did not PASS (${escapeCell(required, 128)}):\n\n${missing.join("\n")}\n`;
  if (input.split("\n").filter(Boolean).length > 100) output += "\n[additional report rows omitted]\n";
  process.stdout.write(clip(output, 20000));
} else {
  console.error("usage: markdown-sanitize.mjs cell [limit] | block | stack-report [required]");
  process.exit(2);
}
