'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const readline = require('readline');
const { spawnSync } = require('child_process');

const root = path.resolve(__dirname, '..');
const MARKER = '.zpack-factory';

const git = (cwd, ...args) => {
  const r = spawnSync('git', args, { cwd, encoding: 'utf8' });
  return r.status === 0 ? r.stdout.trim() : '';
};

// "git@host:owner/name.git" or "https://host/owner/name" -> { host, slug }
function parseRemote(url) {
  const m = url.match(/^(?:[\w.-]+@|https?:\/\/(?:[^@/]+@)?|ssh:\/\/[\w.-]+@)([^:/]+)[:/](.+?)(?:\.git)?\/?$/);
  return m ? { host: m[1], slug: m[2] } : null;
}

function detectRepo(dir, forced) {
  const top = git(dir, 'rev-parse', '--show-toplevel');
  if (!top) throw new Error(`${dir} is not inside a git repository`);
  const remote = parseRemote(git(top, 'remote', 'get-url', 'origin'));
  let flavour = forced;
  if (!flavour) flavour = remote && !/github\.com$/.test(remote.host) ? 'gitlab' : 'github';
  const head = git(top, 'symbolic-ref', '--short', 'refs/remotes/origin/HEAD').replace(/^origin\//, '');
  const base = head || git(top, 'branch', '--show-current') || 'main';
  return {
    top,
    flavour,
    host: remote ? remote.host : '',
    slug: remote ? remote.slug : '',
    base,
    sha: git(top, 'rev-parse', '--short', 'HEAD'),
  };
}

function readJson(file) {
  try { return JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return null; }
}

// Commands a repository really has, found from its own files. Never guessed.
function detectStack(top) {
  const has = (f) => fs.existsSync(path.join(top, f));
  const gates = [];
  let install = '';
  let stack = '';
  if (has('go.mod')) {
    stack = 'Go';
    install = 'go mod download';
    gates.push('go build ./...', 'go vet ./...', 'go test ./...');
  }
  const pkg = readJson(path.join(top, 'package.json'));
  if (pkg) {
    stack = stack ? `${stack} + Node` : 'Node';
    const pm = has('pnpm-lock.yaml') ? 'pnpm' : has('yarn.lock') ? 'yarn' : has('bun.lockb') ? 'bun' : 'npm';
    install = install ? `${install}; ${pm} install` : `${pm} install`;
    for (const s of ['typecheck', 'lint', 'test', 'build']) if (pkg.scripts && pkg.scripts[s]) gates.push(`${pm} run ${s}`);
  }
  if (has('pyproject.toml') || has('requirements.txt')) {
    stack = stack ? `${stack} + Python` : 'Python';
    if (!install) install = has('requirements.txt') ? 'pip install -r requirements.txt' : 'pip install -e .';
    gates.push('pytest');
  }
  if (has('Cargo.toml')) { stack = stack ? `${stack} + Rust` : 'Rust'; gates.push('cargo test'); }
  if (has('Makefile')) {
    const mk = fs.readFileSync(path.join(top, 'Makefile'), 'utf8');
    for (const t of ['lint', 'test', 'build']) {
      if (new RegExp(`^${t}:`, 'm').test(mk) && !gates.some((g) => g.includes(t))) gates.push(`make ${t}`);
    }
  }
  return { stack, install, gates };
}

function detectCi(top, flavour) {
  if (flavour === 'github') {
    const dir = path.join(top, '.github', 'workflows');
    const files = fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => /\.ya?ml$/.test(f)) : [];
    return files.length
      ? { file: '.github/workflows/', jobs: files.join(', '), grep: 'ls .github/workflows' }
      : { file: 'none found', jobs: 'nothing', grep: 'ls .github/workflows' };
  }
  const has = fs.existsSync(path.join(top, '.gitlab-ci.yml'));
  return has
    ? { file: '.gitlab-ci.yml', jobs: 'see the file', grep: "grep -n '^[a-z_-]*:' .gitlab-ci.yml" }
    : { file: 'none found', jobs: 'nothing', grep: 'ls .gitlab-ci.yml' };
}

function readme(top) {
  for (const f of ['README.md', 'readme.md']) {
    const p = path.join(top, f);
    if (!fs.existsSync(p)) continue;
    const para = fs.readFileSync(p, 'utf8').split(/\n\s*\n/).map((s) => s.trim())
      .find((s) => s && !/^(#|!\[|\[!\[|<|```|[-*|>])/.test(s));
    if (para) return para.replace(/\s+/g, ' ').slice(0, 280);
  }
  return '';
}

function gitlabProjectId(info) {
  if (!info.slug) return null;
  const r = spawnSync('glab', ['api', `projects/${encodeURIComponent(info.slug)}`], { encoding: 'utf8', timeout: 10000 });
  if (r.status !== 0) return null;
  try { return String(JSON.parse(r.stdout).id); } catch { return null; }
}

function buildValues(info, flavour) {
  const gh = flavour === 'github';
  const stack = detectStack(info.top);
  const ci = detectCi(info.top, flavour);
  const intro = readme(info.top);
  const today = new Date().toISOString().slice(0, 10);
  const labels = gh
    ? 'status:todo, status:in-progress, status:review, status:blocked, status:done'
    : 'status::todo, status::in-progress, status::review, status::blocked, status::done';
  return {
    GITHUB_REPO: info.slug, GITLAB_PROJECT: info.slug, GITLAB_HOST: info.host,
    ...(gh ? {} : (() => { const id = gitlabProjectId(info); return id ? { PROJECT_ID: id } : {}; })()),
    BASE_BRANCH: info.base, DEFAULT_BRANCH: info.base,
    MERGE_METHOD: 'squash',
    SHORT_SHA: info.sha, DATE: today,
    HANDOFF_LABEL: 'handoff',
    STATUS_LABELS: labels,
    STATUS_IN_PROGRESS: gh ? 'status:in-progress' : 'status::in-progress',
    PRIORITY_LABELS: 'high, medium, low',
    AREA_SCHEME: 'backend, frontend, infra, docs',
    BOARD_NAME: gh ? 'the GitHub Project (optional)' : 'Development',
    INSTALL: stack.install ? '```bash\n' + stack.install + '\n```' : '[?] install command not found in the repository',
    GATES: stack.gates.length
      ? stack.gates.map((g) => `- \`${g}\` [?] not run yet`).join('\n')
      : '- [?] no test, lint or build command found; add the real ones',
    CI_FILE: ci.file, CI_JOBS: ci.jobs, CI_GREP_COMMAND: ci.grep,
    ONE_PARAGRAPH: `${stack.stack ? stack.stack + ' project. ' : ''}${intro || '[?] describe what it is, who uses it, what it talks to.'}`,
    DRAFT_IF_AUTOMERGE: '',
    // optional lines: removed when there is nothing to say
    OTHER_REMOTES: null, AUTO_MERGE: null, ACCOUNT_RULES: '', PROJECT_RULES: null, TOPIC_DOCS: null,
  };
}

function fill(text, values) {
  return text.replace(/^[^\n]*\{\{[^}]*\}\}[^\n]*\n?|\{\{[^}]*\}\}/gm, (m) => {
    // Fill every placeholder on the line; drop the whole line if an optional one has no value.
    let drop = false;
    const out = m.replace(/\{\{([A-Z_]+)(?::[^}]*)?\}\}/g, (all, key) => {
      if (!(key in values)) return all;
      if (values[key] === null) { drop = true; return ''; }
      return values[key];
    });
    return drop ? '' : out;
  });
}

function leftovers(files) {
  const found = [];
  for (const f of files) {
    const text = fs.readFileSync(f, 'utf8');
    const n = (text.match(/\{\{[^}]*\}\}/g) || []).length;
    if (n) found.push({ file: f, n });
  }
  return found;
}

function copyKit(info, flavour, o, written, merged, unchanged) {
  const kit = path.join(root, flavour === 'github' ? 'github' : 'coke');
  const values = buildValues(info, flavour);
  const tdir = path.join(kit, 'templates');
  const skip = new Set(['GLOBAL-AGENTS.md']); // global rules, not a repository file
  const walk = (dir) => fs.readdirSync(dir, { withFileTypes: true }).flatMap((d) =>
    d.isDirectory() ? walk(path.join(dir, d.name)) : [path.join(dir, d.name)]);
  for (const src of walk(tdir)) {
    const rel = path.relative(tdir, src);
    if (skip.has(rel)) continue;
    let dest = path.join(info.top, rel);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    const body = fill(fs.readFileSync(src, 'utf8'), values);
    if (fs.existsSync(dest)) {
      if (fs.readFileSync(dest, 'utf8') === body) { unchanged.push(rel); continue; }
      dest += '.factory';
      merged.push(path.relative(info.top, dest));
    } else written.push(dest);
    fs.writeFileSync(dest, body);
  }
  const envDest = path.join(info.top, '.factory.env');
  if (!fs.existsSync(envDest)) {
    let env = fs.readFileSync(path.join(kit, 'factory.env.example'), 'utf8');
    const set = (k, v) => { env = env.replace(new RegExp(`^${k}=.*$`, 'm'), `${k}="${v}"`); };
    if (flavour === 'github') set('GITHUB_REPO', info.slug); else set('GITLAB_PROJECT', info.slug);
    set('BASE_BRANCH', info.base); set('DEFAULT_BRANCH', info.base);
    fs.writeFileSync(envDest, env);
    written.push(envDest);
  }
  const sdir = path.join(kit, 'scripts');
  const out = path.join(info.top, 'scripts', 'factory');
  fs.mkdirSync(out, { recursive: true });
  for (const f of fs.readdirSync(sdir)) {
    if (!f.endsWith('.sh') || f === 'apply.sh') continue;
    const dest = path.join(out, f);
    fs.copyFileSync(path.join(sdir, f), dest);
    fs.chmodSync(dest, 0o755);
  }
}

function ask(q) {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  return new Promise((res) => rl.question(q, (a) => { rl.close(); res(/^y(es)?$/i.test(a.trim())); }));
}

async function installSkills(flavour, o, pkg) {
  const target = path.resolve((o.target || path.join(os.homedir(), '.claude', 'skills')).replace(/^~(?=$|\/)/, os.homedir()));
  fs.mkdirSync(target, { recursive: true });
  const src = path.join(root, flavour === 'github' ? 'github' : 'coke', 'skills');
  const names = fs.readdirSync(src, { withFileTypes: true })
    .filter((d) => d.isDirectory() && fs.existsSync(path.join(src, d.name, 'SKILL.md'))).map((d) => d.name);
  const foreign = names.filter((n) => {
    const d = path.join(target, n);
    return fs.lstatSync(d, { throwIfNoEntry: false }) && !fs.existsSync(path.join(d, MARKER));
  });
  let replace = false;
  if (foreign.length) {
    console.log(`\n${foreign.length} skill(s) with the same name already exist in ${target} and were not installed by zpack-factory:`);
    console.log('  ' + foreign.join(', '));
    if (o.yes) replace = true;
    else if (process.stdin.isTTY) replace = await ask('Back them up and replace them with the new ones? [y/N] ');
    if (!replace) console.log('  -> kept as they are. Re-run with --yes to back them up and replace.');
  }
  const backup = path.join(target + '.zpack-backup-' + new Date().toISOString().replace(/[:.]/g, '-'));
  let n = 0;
  for (const name of names) {
    const dest = path.join(target, name);
    if (foreign.includes(name)) {
      if (!replace) continue;
      fs.mkdirSync(backup, { recursive: true });
      fs.renameSync(dest, path.join(backup, name));
    } else if (fs.existsSync(dest)) fs.rmSync(dest, { recursive: true, force: true });
    fs.cpSync(path.join(src, name), dest, { recursive: true });
    fs.writeFileSync(path.join(dest, MARKER), `${pkg.version} ${flavour}\n`);
    n++;
  }
  console.log(`skills: ${n}/${names.length} ${flavour} skills installed in ${target}`);
  if (replace && fs.existsSync(backup)) console.log(`        old ones moved to ${backup}`);
}

module.exports = async function setup(o, pkg) {
  const dir = path.resolve(o.rest[0] || process.cwd());
  let info;
  try { info = detectRepo(dir, o.flavour); } catch (e) { console.error(`error: ${e.message}`); process.exit(2); }
  const flavour = info.flavour;
  console.log(`repository: ${info.slug || '(no origin remote)'}  host: ${info.host || '-'}  flavour: ${flavour}  base: ${info.base}`);
  if (!info.slug) console.log('  note: no "origin" remote, so the repository name in .factory.env stays a placeholder.');

  const written = [];
  const merged = [];
  const unchanged = [];
  copyKit(info, flavour, o, written, merged, unchanged);
  console.log(`files: ${written.length} new in ${info.top}`);
  if (unchanged.length) console.log(`       ${unchanged.length} already up to date`);
  if (merged.length) console.log(`       already existed and differ, the new version is beside it as .factory, merge by hand: ${merged.join(', ')}`);

  if (!o.noSkills) await installSkills(flavour, o, pkg);

  if (o.labels) {
    const script = path.join(info.top, 'scripts', 'factory', flavour === 'github' ? 'bootstrap-github.sh' : 'bootstrap-gitlab.sh');
    console.log('\nlabels:');
    spawnSync('bash', [script, '--apply'], { cwd: info.top, stdio: 'inherit' });
  }

  const left = leftovers(written.concat(unchanged.map((m) => path.join(info.top, m)), merged.map((m) => path.join(info.top, m))).filter((f) => /\.(md|factory)$/.test(f)));
  const total = left.reduce((a, b) => a + b.n, 0);
  console.log(`\nplaceholders still open: ${total}${total ? ' (' + left.map((l) => `${path.basename(l.file)} ${l.n}`).join(', ') + ')' : ''}`);
  const boot = `scripts/factory/${flavour === 'github' ? 'bootstrap-github.sh' : 'bootstrap-gitlab.sh'}`;
  console.log('\nNext, in this order:');
  console.log('  1. git switch -c chore/factory-setup                 keep the setup apart from your other changes');
  if (!o.labels) console.log(`  2. ${boot} --apply   create the labels on the host (once per repository; run it without --apply to preview)`);
  console.log('  3. Restart Claude Code, run `claude` in this repository and paste:');
  console.log('       Use factory-onboard. The files already exist in this working tree, do not recreate them or open a worktree.');
  console.log('       Fill the remaining {{PLACEHOLDERS}} from measurements of this repository (run the gate commands in AGENTS.md and');
  console.log('       record the real result and commit). Mark anything you could not measure with [?]. Do not commit.');
  console.log('  4. git diff, read what it filled in, then commit, push and open ONE pull request. Do not merge it yourself.');
  console.log('\nFrom then on: start a session with "Use factory-resume.", end it with "Use factory-handoff."');
  console.log('Nothing has been committed. Full walkthrough: https://github.com/Kenroly05/zpack-factory#walkthrough');
};
