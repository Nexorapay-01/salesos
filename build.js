// Runs on Vercel at deploy time: turns your env variables into public/config.js
const fs = require('fs');
fs.mkdirSync('public', { recursive: true });
const cfg = { url: process.env.SUPABASE_URL || '', key: process.env.SUPABASE_ANON_KEY || '' };
if (!cfg.url || !cfg.key) console.warn('WARNING: SUPABASE_URL / SUPABASE_ANON_KEY not set');
fs.writeFileSync('public/config.js', 'window.CFG=' + JSON.stringify(cfg) + ';');
