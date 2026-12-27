// Bash command string -> simple commands. Spec: shell.yass.yaml
import { folder, GIT_ENV, Tracker, type Trail } from "./dir.ts";

export type SubCommand = {
  raw: string;
  cmd: string;
  args: string[];
  flags: string[];
  env: Record<string, string>;
  wrappers: string[];
  words: string[];
  pipe: number;
  stage: number;
  redirects: string[];
  // The folder it runs in; absent when that isn't certain.
  dir?: string;
  // Where words sit in the parsed input; absent when the text was derived (bash -c, eval).
  spans?: Spans;
};

export type Span = [number, number];
type Spans = { cmd: Span; words: Span[]; env: Record<string, Span> };
type At = Span | null;

// Pipeline ids, unique within one parse() call.
let pipes = 0;

// Shell variables seen during one parse() call, for resolving `$var` args.
type Binding = { value: string; inFn: boolean };
type Scope = {
  vars: Map<string, Binding[]>;
  unknown: Set<string>;
  fns: Set<string>;
  // One entry per open `{`: whether it opened a function body.
  braces: boolean[];
  pendingFn: boolean;
  inFn: WeakSet<SubCommand>;
  trails: WeakMap<SubCommand, Trail>;
};
let scope: Scope;
const newScope = (): Scope => ({
  vars: new Map(),
  unknown: new Set(),
  fns: new Set(),
  braces: [],
  pendingFn: false,
  inFn: new WeakSet(),
  trails: new WeakMap(),
});
// Variants of one sub-command point back to it, so rewrites splice the text as written.
const origins = new WeakMap<SubCommand, SubCommand>();
export const original = (s: SubCommand): SubCommand => origins.get(s) ?? s;

// What one simple command's words yield besides the words themselves.
type Extras = { redirects: string[]; herestrings: string[]; outputs: SubCommand[] };

class ShellError extends Error {}

const RESERVED = new Set([
  "!",
  "{",
  "}",
  "if",
  "then",
  "else",
  "elif",
  "fi",
  "do",
  "done",
  "while",
  "until",
]);
const SHELLS = new Set(["bash", "sh", "zsh"]);
const STOP = new Set([" ", "\t", "\n", ";", "&", "|", "<", ">", "(", ")"]);
const FN_PARENS = /\(\s*\)/y;
const REDIRECT = /&>>|&>|<<<|<<-|<<|>>|>&|<&|<>|>\||>|</y;

// Number of leading words a wrapper consumes, or null when it isn't acting as a wrapper.
type Unwrap = (rest: string[]) => number | null;

const flagsThen =
  (valued: string[]): Unwrap =>
  (rest) => {
    let i = 0;
    while (i < rest.length && rest[i].startsWith("-") && rest[i] !== "-") {
      if (rest[i] === "--") return i + 1;
      i += valued.includes(rest[i]) ? 2 : 1;
    }
    return Math.min(i, rest.length);
  };

const WRAPPERS: Record<string, Unwrap> = {
  sudo: flagsThen(["-u", "-g", "-U", "-C", "-h", "-p", "-r", "-t", "-D"]),
  env: flagsThen(["-u", "-C", "-S"]),
  time: flagsThen(["-f", "-o"]),
  nice: flagsThen(["-n"]),
  timeout: (rest) =>
    Math.min(flagsThen(["-s", "-k", "--signal", "--kill-after"])(rest)! + 1, rest.length),
  xargs: flagsThen(["-I", "-n", "-P", "-L", "-d", "-E", "-s", "-a"]),
  nohup: flagsThen([]),
  doas: flagsThen(["-u", "-C"]),
  exec: flagsThen(["-a"]),
  watch: flagsThen(["-n", "--interval"]),
  // `command -v aws` only looks the name up; nothing runs.
  command: (rest) => {
    const n = flagsThen([])(rest)!;
    return rest.slice(0, n).some((f) => f === "-v" || f === "-V") ? null : n;
  },
  builtin: flagsThen([]),
  "aws-vault": (rest) => {
    if (rest[0] !== "exec") return null;
    const dd = rest.indexOf("--");
    if (dd >= 0) return dd + 1;
    let i = 1;
    while (i < rest.length && rest[i].startsWith("-")) i++;
    return Math.min(i + 1, rest.length);
  },
  uv: (rest) => {
    if (rest[0] !== "run") return null;
    const valued = ["--with", "-w", "--python", "-p", "--project", "--directory"];
    valued.push("--package", "--env-file", "--extra", "--group", "--index");
    return 1 + flagsThen(valued)(rest.slice(1))!;
  },
  op: (rest) => {
    if (rest[0] !== "run") return null;
    const dd = rest.indexOf("--");
    return dd >= 0 ? dd + 1 : null;
  },
};

export function parse(command: string, opts: { expand?: boolean } = {}): SubCommand[] {
  pipes = 0;
  scope = newScope();
  try {
    const out = new Lexer(command, 0).list(false, []);
    return opts.expand === false ? out : expand(out, command);
  } catch {
    return [
      {
        raw: command,
        cmd: "",
        args: [],
        flags: [],
        env: {},
        wrappers: [],
        words: [],
        pipe: 0,
        stage: 0,
        redirects: [],
      },
    ];
  }
}

class Lexer {
  i = 0;
  heredocs: { delim: string; strip: boolean }[] = [];
  // base: offset of s within the parsed input, or null when s is derived text.
  constructor(
    private s: string,
    private base: number | null = null,
  ) {}

  // Commands until EOF, or until the `)` closing a `$(` / `<(` when inSub.
  list(inSub: boolean, wrappers: string[]): SubCommand[] {
    const out: SubCommand[] = [];
    const cwd = new Tracker();
    let depth = 0;
    let pipe = pipes++;
    let stage = 0;
    for (;;) {
      this.blanks();
      const start = this.i;
      const words: string[] = [];
      const at: At[] = [];
      const x: Extras = { redirects: [], herestrings: [], outputs: [] };
      const fed = out.length;
      // Substitutions lexed inside these words mustn't consume a pending `name() {`.
      const pending = scope.pendingFn;
      this.words(words, at, out, wrappers, x);
      scope.pendingFn = pending;
      FN_PARENS.lastIndex = this.i;
      // `name() {` defines a function; the name alone is not a command.
      if (words.length === 1 && /^[A-Za-z_][\w-]*$/.test(words[0]) && FN_PARENS.test(this.s)) {
        scope.fns.add(words[0]);
        scope.pendingFn = true;
        words.length = 0;
      }
      // `p=(a b)` is an array; its value isn't tracked.
      const arr = /^([A-Za-z_]\w*)=$/.exec(words.at(-1) ?? "");
      if (arr && this.s[this.i] === "(") scope.unknown.add(arr[1]);
      feed(out.slice(fed), pipe, stage);
      out.push(...x.outputs);
      const built = build(words, at, this.s.slice(start, this.i).trim(), wrappers);
      // pipe -1 marks this simple command's own subs; nested scripts are already numbered.
      const own = built.filter((b) => b.pipe === -1);
      for (const b of own) Object.assign(b, { pipe, stage });
      const last = own.at(-1);
      last?.redirects.push(...x.redirects);
      const trail = cwd.command(
        words,
        last ?? null,
        stage,
        inFunction(),
        scope.fns.has(last?.cmd ?? ""),
      );
      for (const b of own) scope.trails.set(b, trail);
      out.push(...built);
      if (last && SHELLS.has(last.cmd))
        for (const h of x.herestrings) out.push(...new Lexer(h).list(false, wrappers));
      if (this.i >= this.s.length) {
        if (inSub || depth > 0) throw new ShellError("unterminated (");
        if (this.heredocs.length) throw new ShellError("heredoc has no terminator");
        return out;
      }
      const c = this.s[this.i++];
      if (c === ")") {
        if (depth > 0) depth--;
        else if (inSub) return out;
      } else if (c === "(") depth++;
      else if (c === "\n") this.readHeredocs();
      let piped = false;
      const next = this.s[this.i];
      if (c === "(" || c === ")") cwd.operator(c);
      else if (c === ";") cwd.operator(c);
      else if (c === "\n") {
        // A blank line, or a line that continues after `&&`, ends nothing.
        if (words.length) cwd.operator(";");
      } else if (next === c) cwd.operator(c === "&" ? "&&" : "||");
      else cwd.operator(c === "&" ? "&" : "|");
      if (c === "&" || c === "|") {
        // `|` and `|&` continue a pipeline; `||`, `&&`, and `&` end it.
        piped = c === "|" && next !== "|";
        if (next === c || (c === "|" && next === "&")) this.i++;
      }
      if (piped) stage++;
      else {
        pipe = pipes++;
        stage = 0;
      }
    }
  }

  private blanks() {
    while (this.i < this.s.length) {
      if (this.s[this.i] === " " || this.s[this.i] === "\t") this.i++;
      else if (this.s.startsWith("\\\n", this.i)) this.i += 2;
      else return;
    }
  }

  private words(words: string[], at: At[], out: SubCommand[], wrappers: string[], x: Extras) {
    for (;;) {
      this.blanks();
      const c = this.s[this.i];
      if (c === undefined || c === "\n" || c === ";" || c === "|" || c === "(" || c === ")") return;
      if (c === "&") {
        if (this.s[this.i + 1] !== ">") return;
        this.redirect(out, wrappers, x);
      } else if (c === "<" || c === ">") this.redirect(out, wrappers, x);
      else if (c === "#") while (this.i < this.s.length && this.s[this.i] !== "\n") this.i++;
      else {
        const from = this.i;
        const w = this.word(out, wrappers);
        const next = this.s[this.i];
        if (/^\d+$/.test(w) && (next === "<" || next === ">")) this.redirect(out, wrappers, x);
        else {
          words.push(w);
          at.push(this.base === null ? null : [this.base + from, this.base + this.i]);
        }
      }
    }
  }

  private word(out: SubCommand[], wrappers: string[]): string {
    let w = "";
    while (this.i < this.s.length && !STOP.has(this.s[this.i])) {
      const c = this.s[this.i];
      if (c === "\\") {
        if (this.s[this.i + 1] !== "\n") w += this.s[this.i + 1] ?? "";
        this.i += 2;
      } else if (c === "'") {
        const j = this.s.indexOf("'", this.i + 1);
        if (j < 0) throw new ShellError("unterminated single quote");
        w += this.s.slice(this.i + 1, j);
        this.i = j + 1;
      } else if (c === '"') w += this.dquote(out, wrappers);
      else w += this.dollar(out, wrappers) ?? this.s[this.i++];
    }
    return w;
  }

  private dquote(out: SubCommand[], wrappers: string[]): string {
    let w = "";
    this.i++;
    while (this.i < this.s.length) {
      const c = this.s[this.i];
      if (c === '"') {
        this.i++;
        return w;
      }
      if (c === "\\" && '"\\$`\n'.includes(this.s[this.i + 1] ?? "x")) {
        if (this.s[this.i + 1] !== "\n") w += this.s[this.i + 1];
        this.i += 2;
      } else w += this.dollar(out, wrappers) ?? this.s[this.i++];
    }
    throw new ShellError("unterminated double quote");
  }

  // Substitutions at this.i: parses command bodies into out, returns the source text consumed.
  private dollar(out: SubCommand[], wrappers: string[]): string | null {
    const start = this.i;
    if (this.s[this.i] === "`") {
      let j = this.i + 1;
      while (j < this.s.length && this.s[j] !== "`") j += this.s[j] === "\\" ? 2 : 1;
      if (j >= this.s.length) throw new ShellError("unterminated backtick");
      const base = this.base === null ? null : this.base + this.i + 1;
      out.push(...new Lexer(this.s.slice(this.i + 1, j), base).list(false, wrappers));
      this.i = j + 1;
    } else if (this.s.startsWith("$((", this.i)) {
      let depth = 0;
      let j = this.i + 1;
      for (; j < this.s.length; j++) {
        if (this.s[j] === "(") depth++;
        else if (this.s[j] === ")" && --depth === 0) break;
      }
      if (j >= this.s.length) throw new ShellError("unterminated $((");
      this.i = j + 1;
    } else if (this.s.startsWith("$(", this.i)) {
      this.i += 2;
      out.push(...this.list(true, wrappers));
    } else if (this.s.startsWith("${", this.i)) {
      const j = this.s.indexOf("}", this.i);
      if (j < 0) throw new ShellError("unterminated ${");
      this.i = j + 1;
    } else return null;
    return this.s.slice(start, this.i);
  }

  private redirect(out: SubCommand[], wrappers: string[], x: Extras) {
    REDIRECT.lastIndex = this.i;
    const op = REDIRECT.exec(this.s)![0];
    this.i += op.length;
    if ((op === "<" || op === ">") && this.s[this.i] === "(") {
      this.i++;
      // <(…) feeds the command; >(…) is fed by it, so it stays its own pipeline.
      (op === "<" ? out : x.outputs).push(...this.list(true, wrappers));
      return;
    }
    if ((op === ">&" || op === "<&") && /[0-9-]/.test(this.s[this.i] ?? "")) {
      while (/[0-9-]/.test(this.s[this.i] ?? "")) this.i++;
      return;
    }
    this.blanks();
    const target = this.word(out, wrappers);
    if (target === "") throw new ShellError(`missing target after ${op}`);
    if (op === "<<" || op === "<<-") this.heredocs.push({ delim: target, strip: op === "<<-" });
    else if (op === "<<<") x.herestrings.push(target);
    else x.redirects.push(target);
  }

  private readHeredocs() {
    for (const h of this.heredocs.splice(0)) {
      for (;;) {
        if (this.i >= this.s.length) throw new ShellError(`heredoc ${h.delim} has no terminator`);
        let j = this.s.indexOf("\n", this.i);
        if (j < 0) j = this.s.length;
        const line = this.s.slice(this.i, j);
        this.i = Math.min(j + 1, this.s.length);
        if ((h.strip ? line.replace(/^\t+/, "") : line) === h.delim) break;
      }
    }
  }
}

function build(words: string[], at: At[], raw: string, wrappers: string[]): SubCommand[] {
  let i = 0;
  const def = words[0] === "function" && words.length > 1;
  if (def) {
    scope.fns.add(words[1].replace(/\(\)$/, ""));
    scope.pendingFn = true;
    i = 2;
  }
  for (; i < words.length && RESERVED.has(words[i]); i++) {
    if (words[i] === "{") {
      scope.braces.push(scope.pendingFn);
      scope.pendingFn = false;
    } else if (words[i] === "}") scope.braces.pop();
  }
  // A body that isn't `{…}` (e.g. a subshell) isn't tracked as a function.
  if (!def && i < words.length) scope.pendingFn = false;
  const env: Record<string, string> = {};
  const envAt: Record<string, At> = {};
  for (; i < words.length; i++) {
    const m = /^([A-Za-z_][A-Za-z0-9_]*)=(.*)$/s.exec(words[i]);
    if (!m) break;
    env[m[1]] = m[2];
    envAt[m[1]] = at[i];
  }
  if (i >= words.length) {
    // A bare `p=value` sets a shell variable.
    for (const [k, v] of Object.entries(env)) bind(k, v, inFunction());
    return [];
  }
  // A substitution in command position isn't a path; keep it whole.
  const cmd = /[$`]/.test(words[i]) ? words[i] : words[i].split("/").pop()!;
  const rest = words.slice(i + 1);
  const restAt = at.slice(i + 1);
  const n = WRAPPERS[cmd]?.(rest) ?? null;
  if (n !== null) {
    const inner = rest.slice(n);
    // watch runs a single quoted argument through sh -c.
    const nested =
      cmd === "watch" && inner.length === 1 && /\s/.test(inner[0])
        ? new Lexer(inner[0]).list(false, [...wrappers, cmd])
        : build(inner, restAt.slice(n), raw, [...wrappers, cmd]);
    const spans = spansOf(at[i], restAt.slice(0, n), envAt);
    return [make(raw, cmd, rest.slice(0, n), env, wrappers, spans), ...nested];
  }
  const sub = make(raw, cmd, rest, env, wrappers, spansOf(at[i], restAt, envAt));
  if (cmd === "find") return [sub, ...findExec(rest, restAt, raw, wrappers)];
  const script = SHELLS.has(cmd) ? cScript(rest) : cmd === "eval" ? rest.join(" ") : null;
  return script === null ? [sub] : [sub, ...new Lexer(script).list(false, wrappers)];
}

const EXEC = new Set(["-exec", "-execdir", "-ok", "-okdir"]);

// Commands find runs: the words after -exec up to `;` or `+`.
function findExec(rest: string[], restAt: At[], raw: string, wrappers: string[]): SubCommand[] {
  const out: SubCommand[] = [];
  for (let i = 0; i < rest.length; i++) {
    if (!EXEC.has(rest[i])) continue;
    let j = i + 1;
    while (j < rest.length && rest[j] !== ";" && rest[j] !== "+") j++;
    out.push(...build(rest.slice(i + 1, j), restAt.slice(i + 1, j), raw, [...wrappers, "find"]));
    i = j;
  }
  return out;
}

// Substitution output feeds the command it sits in: move those subs into its
// pipeline between the previous stage and its own, keeping their order.
function feed(subs: SubCommand[], pipe: number, stage: number) {
  const max = new Map<number, number>();
  for (const s of subs) max.set(s.pipe, Math.max(max.get(s.pipe) ?? 0, s.stage));
  for (const s of subs)
    Object.assign(s, {
      stage: stage - 1 + (s.stage + 1) / (max.get(s.pipe)! + 2),
      pipe,
    });
}

function make(
  raw: string,
  cmd: string,
  words: string[],
  env: Record<string, string>,
  wrappers: string[],
  spans: Spans | undefined,
): SubCommand {
  const args: string[] = [];
  const flags: string[] = [];
  let positional = false;
  for (const w of words) {
    if (!positional && w === "--") positional = true;
    else if (!positional && w.length > 1 && w.startsWith("-")) flags.push(w.split("=")[0]);
    else args.push(w);
  }
  const sub: SubCommand = {
    raw,
    cmd,
    args,
    flags,
    env,
    wrappers,
    words,
    pipe: -1,
    stage: 0,
    redirects: [],
    spans,
  };
  if (inFunction()) scope.inFn.add(sub);
  return sub;
}

const inFunction = () => scope.braces.includes(true);

function bind(name: string, value: string, inFn: boolean) {
  const b = scope.vars.get(name) ?? [];
  b.push({ value, inFn });
  scope.vars.set(name, b);
}

// Most variants one sub-command may expand to; past this, it stays as written.
const MAX_VARIANTS = 32;
const DECLARE = new Set(["export", "local", "declare", "typeset", "readonly"]);
const READS = new Set(["read", "getopts", "mapfile", "readarray", "select"]);
const REF = /\$(?:\{([A-Za-z_]\w*|\d+)\}|([A-Za-z_]\w*|\d))/g;

// Replace each sub-command whose `$var` words all resolve with one copy per value.
// Flow-insensitive: a variable can take any value assigned anywhere in the command.
function expand(subs: SubCommand[], command: string): SubCommand[] {
  const calls: SubCommand[] = [];
  // `set -- words` replaces $1, $2, ...; keep each one to read its words later.
  const sets: SubCommand[] = [];
  for (const s of subs) {
    const inFn = scope.inFn.has(s);
    if (scope.fns.has(s.cmd)) calls.push(s);
    if (s.cmd === "set" && s.words[0] === "--") sets.push(s);
    if (DECLARE.has(s.cmd))
      for (const a of s.args) {
        const m = /^([A-Za-z_]\w*)=(.*)$/s.exec(a);
        if (m) bind(m[1], m[2], inFn);
      }
    if (READS.has(s.cmd) || (s.cmd === "printf" && s.flags.includes("-v")))
      for (const a of s.args) scope.unknown.add(a);
    if (s.cmd === "for" && s.args.length) {
      const [name, kw, ...items] = s.args;
      // `$x` or globs in the list word-split or expand at run time.
      if (kw !== "in" || items.some((w) => /[$`*?[]/.test(w))) scope.unknown.add(name);
      else for (const w of items) bind(name, w, inFn);
    }
  }

  const resolve = (ref: string, inFn: boolean, depth: number): string[] | null => {
    if (depth > 5) return null;
    if (/^\d+$/.test(ref)) {
      const n = Number(ref);
      if (n === 0 || (!(inFn && calls.length) && !sets.length)) return null;
      const out: string[] = [];
      if (inFn)
        for (const c of calls) {
          if (c.words.length < n) return null;
          const v = text(c.words[n - 1], scope.inFn.has(c), depth + 1);
          if (!v) return null;
          out.push(...v);
        }
      for (const lists of sets.map((st) => setLists(st, depth))) {
        if (!lists) return null;
        for (const l of lists) {
          if (l.length < n) return null;
          out.push(l[n - 1]);
        }
      }
      return out;
    }
    const bs = scope.vars.get(ref);
    if (!bs || scope.unknown.has(ref)) return null;
    const out: string[] = [];
    for (const b of bs) {
      const v = text(b.value, b.inFn, depth + 1);
      if (!v) return null;
      out.push(...v);
    }
    return out;
  };

  // Every value a word can take, or null when any part of it is unknown.
  const text = (w: string, inFn: boolean, depth: number): string[] | null => {
    if (/[$`]/.test(w.replace(REF, ""))) return null;
    let out = [""];
    let last = 0;
    for (const m of w.matchAll(REF)) {
      const vs = resolve(m[1] ?? m[2], inFn, depth);
      if (!vs) return null;
      const lit = w.slice(last, m.index);
      out = out.flatMap((o) => [...new Set(vs)].map((v) => o + lit + v));
      if (out.length > MAX_VARIANTS) return null;
      last = m.index! + m[0].length;
    }
    return [...new Set(out.map((o) => o + w.slice(last)))];
  };

  // Every positional list one `set --` can produce. Unquoted words split on whitespace, as the shell does.
  const setLists = (st: SubCommand, depth: number): string[][] | null => {
    if (!st.spans) return null;
    let lists: string[][] = [[]];
    for (let i = 1; i < st.words.length; i++) {
      const vals = text(st.words[i], scope.inFn.has(st), depth + 1);
      if (!vals) return null;
      const quoted = /["']/.test(command.slice(...st.spans.words[i]));
      const parts = vals.map((v) => (quoted ? [v] : v.split(/\s+/).filter(Boolean)));
      lists = lists.flatMap((l) => parts.map((p) => [...l, ...p]));
      if (lists.length > MAX_VARIANTS) return null;
    }
    return lists;
  };

  // The one value of a `cd` or `git -C` word. An unset $TMPDIR stays as written, $HOME becomes ~,
  // and a plain `mktemp -d` is some folder in $TMPDIR.
  const MKTEMP = /^(\$\(mktemp -d\)|`mktemp -d`)/;
  // Stands for the unset $TMPDIR while other variables resolve.
  const TMP = "\0";
  const place = (w: string, inFn: boolean): string | null => {
    const word = w.replace(MKTEMP, `${TMP}/mktemp`).replace(REF, (ref, a, b) => {
      const name = a ?? b;
      const vals = scope.vars.get(name);
      if (scope.unknown.has(name)) return ref;
      if (!vals) return name === "TMPDIR" ? TMP : name === "HOME" ? "~" : ref;
      return vals.length === 1 && MKTEMP.exec(vals[0].value)?.[0] === vals[0].value
        ? `${TMP}/mktemp`
        : ref;
    });
    const vals = text(word, inFn, 0);
    return vals?.length === 1 ? vals[0].replace(TMP, "$TMPDIR") : null;
  };
  const gitMoved = GIT_ENV.some((k) => scope.vars.has(k) || scope.unknown.has(k));
  const locate = (s: SubCommand, from: SubCommand): SubCommand => {
    if (gitMoved && s.cmd === "git") return s;
    const dir = folder(s, scope.trails.get(from) ?? null, (w) => place(w, scope.inFn.has(from)));
    if (dir !== undefined) s.dir = dir;
    return s;
  };

  return subs.flatMap((s) => {
    const inFn = scope.inFn.has(s);
    const envKeys = Object.keys(s.env);
    const parts = [...s.words, ...envKeys.map((k) => s.env[k])];
    if (!parts.some((p) => p.includes("$"))) return [locate(s, s)];
    // One choice list per word; the variants are their cross product.
    const choices = parts.map((p) => (p.includes("$") ? text(p, inFn, 0) : [p]));
    if (choices.some((c) => !c)) return [locate(s, s)];
    const total = choices.reduce((n, c) => n * c!.length, 1);
    if (total > MAX_VARIANTS) return [locate(s, s)];
    let combos: string[][] = [[]];
    for (const c of choices) combos = combos.flatMap((p) => c!.map((v) => [...p, v]));
    return combos.map((vals) => {
      const words = vals.slice(0, s.words.length);
      const env = Object.fromEntries(envKeys.map((k, j) => [k, vals[s.words.length + j]]));
      const v = {
        ...make(s.raw, s.cmd, words, env, s.wrappers, s.spans),
        pipe: s.pipe,
        stage: s.stage,
      };
      v.redirects = s.redirects;
      origins.set(v, s);
      return locate(v, s);
    });
  });
}

// Spans only when every word maps to the input.
function spansOf(cmd: At, words: At[], env: Record<string, At>): Spans | undefined {
  const all = [cmd, ...words, ...Object.values(env)];
  if (all.some((a) => a === null)) return undefined;
  return {
    cmd: cmd!,
    words: words as Span[],
    env: env as Record<string, Span>,
  };
}

// The script of `bash -c script`, or null.
function cScript(rest: string[]): string | null {
  const c = rest.findIndex((w) => /^-[a-zA-Z]*c[a-zA-Z]*$/.test(w));
  if (c < 0) return null;
  return rest.slice(c + 1).find((w) => !w.startsWith("-")) ?? null;
}
