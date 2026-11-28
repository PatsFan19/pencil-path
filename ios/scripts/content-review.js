#!/usr/bin/env node
// Builds the proofreading page (every lesson, question, answer and "why") from the lesson JSON.
// Usage: node ios/scripts/content-review.js [output.html]   (default: ios/content-review.html, git-ignored)
const fs = require("fs");
const path = require("path");

const contentDir = path.join(__dirname, "..", "PencilPath", "Resources", "Content");
const out = process.argv[2] || path.join(__dirname, "..", "content-review.html");
const template = fs.readFileSync(path.join(__dirname, "content-review-template.html"), "utf8");

const read = f => JSON.parse(fs.readFileSync(path.join(contentDir, f), "utf8"));
const files = fs.readdirSync(contentDir).sort();
const units = files.filter(f => /^g\d-u\d+\.json$/.test(f)).map(read).sort((a, b) => a.grade - b.grade || a.unit - b.unit);
const placements = files.filter(f => /^placement-g\d\.json$/.test(f)).map(read);

// Escape "</" so lesson text can never close the script tag early.
const data = JSON.stringify({ units, placements }).replace(/<\//g, "<\\/");
fs.writeFileSync(out, template.replace("__DATA__", data));
const questions = units.reduce((n, u) => n + u.weeks.reduce((m, w) => m + w.lessons.length * 6 + (w.review ? 6 : 0), 0), 0);
console.log(`Wrote ${out}: ${units.length} units, ${questions} questions, ${placements.length} placement checks`);
