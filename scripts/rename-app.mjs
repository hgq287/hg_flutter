#!/usr/bin/env node
// Renames display name, bundle ID, Android applicationId, and deep-link scheme.
// Usage: node scripts/rename-app.mjs --name "My App" --bundle-id com.acme.app --scheme myapp [--dry-run]

import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(__dirname, '..');

function getArg(flag) {
  const idx = process.argv.indexOf(flag);
  if (idx === -1 || idx + 1 >= process.argv.length) return null;
  return process.argv[idx + 1];
}

const appName = getArg('--name');
const bundleId = getArg('--bundle-id');
const scheme = getArg('--scheme');
const dryRun = process.argv.includes('--dry-run');

if (!appName && !bundleId && !scheme) {
  console.error('Usage: node scripts/rename-app.mjs --name "My App" --bundle-id com.acme.app --scheme myapp [--dry-run]');
  process.exit(1);
}

const targets = [
  'android/app/build.gradle',
  'ios/Runner/Info.plist',
  'ios/Configs/Dev.xcconfig',
  'ios/Configs/Staging.xcconfig',
  'ios/Configs/Prod.xcconfig',
  'lib/app/router.dart',
];

let changedFiles = 0;

for (const rel of targets) {
  const full = path.join(root, rel);
  if (!fs.existsSync(full)) continue;
  let content = fs.readFileSync(full, 'utf8');
  const before = content;

  if (appName) {
    content = content.replaceAll('HG Starter', appName);
  }
  if (bundleId) {
    content = content.replaceAll('com.example.hg_flutter', bundleId);
    content = content.replaceAll('com.example.hgFlutter', bundleId);
  }
  if (scheme) {
    content = content.replaceAll('hgapp://', `${scheme}://`);
    content = content.replaceAll('deepLinkScheme: "hgapp"', `deepLinkScheme: "${scheme}"`);
    content = content.replaceAll('<string>hgapp</string>', `<string>${scheme}</string>`);
  }

  if (content !== before) {
    changedFiles += 1;
    console.log(`${dryRun ? '[dry-run] would update' : 'updated'}: ${rel}`);
    if (!dryRun) {
      fs.writeFileSync(full, content, 'utf8');
    }
  }
}

console.log(`Done (${changedFiles} file(s) ${dryRun ? 'matched' : 'updated'}).`);
