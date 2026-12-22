#!/usr/bin/env node
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

function parseArgs(argv) {
  const args = {};
  for (let i = 2; i < argv.length; i++) {
    const key = argv[i];
    if (!key.startsWith('--')) continue;
    const name = key.slice(2);
    const next = argv[i + 1];
    if (next !== undefined && !next.startsWith('--')) {
      args[name] = next;
      i++;
    } else {
      args[name] = true;
    }
  }
  return args;
}

function sha256File(filePath) {
  const hash = createHash('sha256');
  hash.update(readFileSync(filePath));
  return hash.digest('hex');
}

const args = parseArgs(process.argv);
const version = String(args.version || '').replace(/^v/, '');
const tag = args.tag;
if (!/^\d+\.\d+\.\d+$/.test(version) || !/^v\d+\.\d+\.\d+-build\.[1-9]\d*$/.test(tag) ||
    !tag.startsWith(`v${version}-build.`)) throw new Error('Expected matching vX.Y.Z-build.N tag');
const repo = args.repo || 'DeepTechSolutionsLLC/deep-remote-viewer';
const artifactsDir = args['artifacts-dir'] || 'release-artifacts';
const outputPath = args.output || 'latest.json';
const notes = (typeof args.notes === 'string' && args.notes.trim()) ||
  (typeof args['notes-file'] === 'string' && existsSync(args['notes-file'])
    ? readFileSync(args['notes-file'], 'utf8').trim() : '') ||
  `Deep Remote Viewer ${version}`;

const files = existsSync(artifactsDir) ? readdirSync(artifactsDir) : [];

const matchers = [
  ['macos-arm64', (f) => f === `DeepRemoteViewer-${version}-arm64.zip`],
  ['macos-x86_64', (f) => f === `DeepRemoteViewer-${version}-x86_64.zip`],
  ['windows-x64-setup', (f) => f === `DeepRemoteViewer-${version}-windows-x64-setup.exe`],
  ['windows-x64', (f) => f === `DeepRemoteViewer-${version}-windows-x64.zip`],
  ['linux-arch-x86_64', (f) => /^drv-.*\.pkg\.tar\.zst$/.test(f)],
];

const required = [`DeepRemoteViewer-${version}-arm64.zip`, `DeepRemoteViewer-${version}-arm64.dmg`];
if (!args['macos-only']) required.push(
  `DeepRemoteViewer-${version}-windows-x64.zip`, `DeepRemoteViewer-${version}-windows-x64-setup.exe`);
const missing = required.filter(name => !files.includes(name));
if (missing.length) throw new Error('Missing release artifacts: ' + missing.join(', '));
const platforms = {};
for (const [platformKey, match] of matchers) {
  if (args['macos-only'] && platformKey !== 'macos-arm64') continue;
  const filename = files.find(match);
  if (!filename) continue;
  const fullPath = join(artifactsDir, filename);
  platforms[platformKey] = {
    version,
    urls: [
      `https://github.com/${repo}/releases/download/${tag}/${filename}`,
    ],
    sha256: sha256File(fullPath),
  };
}

let notesI18n = undefined;
if (args['notes-i18n-file'] && existsSync(args['notes-i18n-file'])) {
  notesI18n = JSON.parse(readFileSync(args['notes-i18n-file'], 'utf8'));
}

const manifest = {
  version,
  releaseUrl: `https://github.com/${repo}/releases/tag/${tag}`,
  pubDate: new Date().toISOString().slice(0, 10),
  notes,
  ...(notesI18n ? { notesI18n } : {}),
  platforms,
};

mkdirSync(dirname(outputPath), { recursive: true });
writeFileSync(outputPath, JSON.stringify(manifest, null, 2) + '\n', 'utf8');
console.log(`Generated ${outputPath} for v${version} with platforms: ${Object.keys(platforms).join(', ') || '(none)'}`);
