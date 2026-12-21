#!/usr/bin/env node
'use strict';
// Launcher for the system-wide install: 'netflix-tv setup' fetches the external
// assets into the user's data directory, 'netflix-tv [options]' starts the app
// with them. Options are those of src/app/main.cjs (see --help).
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const readline = require('node:readline');
const ROOT = __dirname.startsWith('/usr/bin') ? '/usr/lib/netflix-tv-linux' : fs.realpathSync(__dirname);
const { ensureAssets, manifest } = require(path.join(ROOT, 'packaging/bootstrap-assets.cjs'));
const BUILD = manifest.buildId;
const home = os.homedir();
const DEST = path.join(process.env.XDG_DATA_HOME || path.join(home, '.local/share'), 'netflix-tv/assets', 'appimage-' + BUILD);

function ask(question) {
  if (process.env.NETFLIX_TV_SETUP_ACCEPT === '1') return Promise.resolve(true);
  if (!process.stdin.isTTY) return Promise.resolve(false);
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  return new Promise(resolve => rl.question(question, answer => { rl.close(); resolve(/^(y|yes)$/i.test(answer.trim())); }));
}
async function setup() {
  if (!fs.existsSync(path.join(DEST, 'setup-manifest.json'))) {
    console.log('This downloads the TV interface scripts from Netflix (assets.nflxext.com, occ.a.nflxso.net)\n' +
      'and takes the Widevine library from an installed Chrome/Chromium/Brave, or downloads it from\n' +
      'Google (dl.google.com; terms: https://www.google.com/chrome/terms/).\nDestination: ' + DEST);
    if (!await ask('Continue? [y/N] ')) { console.error('Nothing was downloaded. (NETFLIX_TV_SETUP_ACCEPT=1 answers yes.)'); return 1; }
  }
  const result = await ensureAssets({ destination: DEST, progress: message => console.log(message) });
  console.log('Assets ready: ' + result.assetsDir);
  return 0;
}
function configuredKeys() {
  try { return Object.keys(JSON.parse(fs.readFileSync(path.join(process.env.XDG_CONFIG_HOME || path.join(home, '.config'), 'netflix-tv/config.json'), 'utf8'))); }
  catch { return []; }
}
async function main(args) {
  if (args[0] === 'setup') return setup();
  const { main: run } = require(path.join(ROOT, 'src/app/main.cjs'));
  const passthrough = ['--help', '-h', '--check', '--diagnostic', '--config', '--bundle-manifest'].some(flag => args.includes(flag));
  const set = new Set(configuredKeys());
  const extra = [];
  const add = (flag, key, value) => { if (!args.includes(flag) && !set.has(key)) extra.push(flag, value); };
  if (!passthrough) {
    add('--native-dir', 'nativeDir', path.join(ROOT, 'native'));
    if (!args.includes('--assets-dir') && !set.has('assetsDir')) {
      if (!fs.existsSync(path.join(DEST, 'setup-manifest.json'))) { console.error("No assets yet: run 'netflix-tv setup' first, or pass --assets-dir."); return 1; }
      extra.push('--assets-dir', DEST);
      add('--build-id', 'buildId', BUILD);
      add('--ui-mode', 'uiMode', 'modern');
      if (fs.existsSync(path.join(DEST, 'trust/ca.pem'))) add('--ca-file', 'caFile', path.join(DEST, 'trust/ca.pem'));
    }
  }
  return run([...extra, ...args]);
}
main(process.argv.slice(2)).then(code => { process.exitCode = code; }, error => {
  console.error('netflix-tv: ' + (error.code || 'STARTUP_ERROR') + (error.code ? ': ' + error.message : ''));
  process.exitCode = 2;
});
