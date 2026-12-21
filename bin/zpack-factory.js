#!/usr/bin/env node
'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');

const root = path.resolve(__dirname, '..');
const pkg = require('../package.json');
const MARKER = '.zpack-factory';

const HELP = `zpack-factory ${pkg.version}

Usage:
  zpack-factory setup [repo-dir] [--yes] [--labels]  one step: detect the repository, write its files, install the skills
  zpack-factory install [--github] [--target DIR]   copy the 10 skills (default: ~/.claude/skills)
  zpack-factory init <repo-dir> [--github]          add templates, .factory.env and scripts to a repository checkout
  zpack-factory list [--github]                     list the skills
  zpack-factory path [--github]                     print the kit directory (for ZPACK_FACTORY)

setup picks GitHub or GitLab from the "origin" remote (override with --github or --gitlab). It never overwrites a file
(an existing one gets a .factory copy beside it) and never commits. For skills of the same name that you installed yourself,
it asks first and moves them to a backup folder (--yes answers yes, --no-skills skips the skills, --labels also creates the labels).

--github selects the GitHub flavour (gh); the default for install/init is the GitLab flavour (glab).
Install one flavour, not both: the skill names are the same.
`;

function parse(argv) {
  const o = { cmd: argv[0], github: false, flavour: null, yes: false, labels: false, noSkills: false, target: null, rest: [] };
  for (let i = 1; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--github') { o.github = true; o.flavour = 'github'; }
    else if (a === '--gitlab') o.flavour = 'gitlab';
    else if (a === '--yes' || a === '-y') o.yes = true;
    else if (a === '--labels') o.labels = true;
    else if (a === '--no-skills') o.noSkills = true;
    else if (a === '--target') o.target = argv[++i];
    else o.rest.push(a);
  }
  return o;
}

function die(msg) {
  console.error(`error: ${msg}`);
  process.exit(2);
}

const kitDir = (o) => path.join(root, o.github ? 'github' : 'coke');

function skills(o) {
  const dir = path.join(kitDir(o), 'skills');
  return fs
    .readdirSync(dir, { withFileTypes: true })
    .filter((d) => d.isDirectory() && fs.existsSync(path.join(dir, d.name, 'SKILL.md')))
    .map((d) => path.join(dir, d.name));
}

function description(skillDir) {
  const text = fs.readFileSync(path.join(skillDir, 'SKILL.md'), 'utf8');
  const m = text.match(/^description:\s*"?(.*?)"?\s*$/m);
  return m ? m[1] : '';
}

function install(o) {
  const target = path.resolve((o.target || path.join(os.homedir(), '.claude', 'skills')).replace(/^~(?=$|\/)/, os.homedir()));
  fs.mkdirSync(target, { recursive: true });
  const flavour = o.github ? 'github' : 'gitlab';
  let n = 0;
  for (const src of skills(o)) {
    const name = path.basename(src);
    const dest = path.join(target, name);
    if (fs.existsSync(dest) || fs.lstatSync(dest, { throwIfNoEntry: false })) {
      if (!fs.existsSync(path.join(dest, MARKER))) {
        console.error(`skip ${name}: ${dest} exists and was not installed by zpack-factory`);
        continue;
      }
      fs.rmSync(dest, { recursive: true, force: true });
    }
    fs.cpSync(src, dest, { recursive: true });
    fs.writeFileSync(path.join(dest, MARKER), `${pkg.version} ${flavour}\n`);
    n++;
  }
  console.log(`installed ${n} ${flavour} skills into ${target}`);
  console.log(`next: zpack-factory init <repo-dir>${o.github ? ' --github' : ''}`);
}

function init(o) {
  const dir = o.rest[0];
  if (!dir) die('usage: zpack-factory init <repo-dir> [--github]');
  const script = path.join(kitDir(o), 'scripts', 'apply.sh');
  const r = spawnSync('bash', [script, path.resolve(dir), '--with-scripts'], { stdio: 'inherit' });
  if (r.error) die(`cannot run bash: ${r.error.message}`);
  process.exit(r.status === null ? 1 : r.status);
}

function list(o) {
  for (const s of skills(o)) console.log(`${path.basename(s).padEnd(24)} ${description(s).slice(0, 90)}`);
}

const o = parse(process.argv.slice(2));
switch (o.cmd) {
  case 'setup': require('../lib/setup')(o, pkg).catch((e) => die(e.message)); break;
  case 'install': install(o); break;
  case 'init': init(o); break;
  case 'list': list(o); break;
  case 'path': console.log(kitDir(o)); break;
  case '-v': case '--version': console.log(pkg.version); break;
  case undefined: case '-h': case '--help': case 'help': console.log(HELP); break;
  default: console.error(`unknown command: ${o.cmd}\n`); console.error(HELP); process.exit(2);
}
