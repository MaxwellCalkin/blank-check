// Search a post for private strings before it is sent: node ops/scan-post.cjs FILE
// Prints counts only, never the strings. Exit 0 means nothing was found.
const fs = require('fs'), os = require('os'), { execSync } = require('child_process');
const terms = new Set([os.userInfo().username, os.homedir(), os.homedir().replace(/\\/g, '/'), os.hostname(),
  execSync('git config user.email').toString().trim()]);
if (fs.existsSync('.env.local')) for (const l of fs.readFileSync('.env.local', 'utf8').split(/\r?\n/)) {
  const v = l.split('=').slice(1).join('=').replace(/["']/g, '').trim(); if (v.length > 5) terms.add(v);
}
const base = terms.size, r = JSON.parse(fs.readFileSync('ops/export-redactions.json', 'utf8')); delete r.about;
(function walk(o) { if (typeof o === 'string') { if (o.length > 3) terms.add(o); } else if (o) Object.values(o).forEach(walk); })(r);
if (terms.size < base + 20) { console.error('too few redaction entries read: the file changed shape'); process.exit(2); }
const text = fs.readFileSync(process.argv[2], 'utf8').toLowerCase();
const hits = [...terms].filter(t => t && text.includes(t.toLowerCase())).length;
console.log(`terms ${terms.size}, hits ${hits}`); process.exit(hits ? 1 : 0);
