// Tracks which folder each simple command is known to run in. Spec: shell.yass.yaml
// "Known" means the command can't run anywhere else: after a failed `cd /tmp/x;`, the next
// command would run in the session's folder, so only `&&`, `|| exit`, and `set -e` count.

// The `cd` words that lead to the folder, as written; null when it isn't known.
export type Trail = string[] | null;
export type Op = "&&" | "||" | "|" | "&" | ";" | "(" | ")";
type Command = {
  cmd: string;
  args: string[];
  flags: string[];
  words: string[];
  wrappers: string[];
};

const OPENS = new Set(["if", "while", "until", "{", "for", "select", "case"]);
const CLOSES = new Set(["fi", "done", "}", "esac"]);
const LEADS = new Set(["!", "then", "else", "elif", "do"]);
// Commands that can change the folder in ways the text doesn't show.
const MOVERS = new Set(["pushd", "popd", "eval", "source", "."]);

const START = {
  // The folder at the start of a statement, and at this point in it.
  firm: null as Trail,
  cur: null as Trail,
  // What the last command's cd leads to; undefined when it wasn't a cd.
  next: undefined as Trail | undefined,
  // Per statement: commands seen, whether one moved, and whether `||` came up.
  count: 0,
  moved: false,
  or: false,
  // The folder that holds once `|| exit` has run.
  orExit: null as Trail,
  exits: false,
  errexit: false,
  // Open if, loop, case, and brace blocks, where a cd may not run.
  nest: 0,
};

export class Tracker {
  private s = { ...START };
  private stack: (typeof START)[] = [];

  // Record a simple command, and return the folder it runs in. `sub` is null when it has no
  // plain command: only assignments or reserved words, or more than one behind a wrapper.
  command(words: string[], sub: Command | null, stage: number, inFn: boolean, fn: boolean): Trail {
    const s = this.s;
    if (!words.length) return s.cur;
    let negated = false;
    for (const w of words) {
      if (OPENS.has(w)) s.nest++;
      else if (CLOSES.has(w)) s.nest--;
      else if (!LEADS.has(w)) break;
      negated ||= w === "!";
    }
    if (words[0] === "function" && words.includes("{")) s.nest++;
    // A function's body runs wherever it's called from.
    const here = inFn && !s.moved ? null : s.cur;
    s.next = undefined;
    if (!sub) return here;
    s.count++;
    s.exits = s.orExit !== null && stage === 0 && (sub.cmd === "exit" || sub.cmd === "return");
    if (sub.cmd === "cd") {
      const [to] = sub.args;
      // `sudo cd` and the like move only their own process.
      const inShell = sub.wrappers.every((w) => w === "builtin" || w === "command");
      const plain =
        inShell && !negated && stage === 0 && !s.or && sub.args.length === 1 && to !== "-";
      s.moved = true;
      s.next = !plain ? null : /^[/~$]/.test(to) ? [to] : here && [...here, to];
    } else if (fn || MOVERS.has(sub.cmd)) {
      s.moved = true;
      s.next = null;
    } else if (sub.cmd === "set") {
      if (sub.words.some((w) => /^-[a-z]*e/.test(w)) || sub.args.includes("errexit"))
        s.errexit = true;
      if (sub.words.some((w) => /^\+/.test(w))) s.errexit = false;
    }
    return here;
  }

  operator(op: Op) {
    const s = this.s;
    const { next } = s;
    s.next = undefined;
    if (op === "(") {
      this.stack.push({ ...s });
      this.s = { ...START, firm: s.cur, cur: s.cur, errexit: s.errexit };
    } else if (op === ")") this.s = this.stack.pop() ?? s;
    else if (op === "&&") {
      if (next !== undefined) s.cur = next;
    } else if (op === "||") {
      s.orExit = s.or || !s.moved ? null : next === undefined ? s.cur : next;
      s.or = true;
      s.cur = null;
    } else if (op === ";") {
      if (s.moved) {
        const alone = s.errexit && s.count === 1 && next !== undefined ? next : null;
        s.firm = s.nest > 0 ? null : s.exits ? s.orExit : alone;
      }
      this.endStatement();
    }
    // A background list runs in a subshell, so its cd doesn't last.
    else if (op === "&") this.endStatement();
  }

  private endStatement() {
    Object.assign(this.s, {
      cur: this.s.firm,
      count: 0,
      moved: false,
      or: false,
      orExit: null,
      exits: false,
    });
  }
}

// Wrappers that can run a command in another folder than the shell's.
const RELOCATES = new Set(["env", "sudo", "doas", "uv", "find", "xargs", "watch"]);
const GIT_ELSEWHERE = ["--git-dir", "--work-tree"];
export const GIT_ENV = ["GIT_DIR", "GIT_WORK_TREE"];

type Located = Command & { env: Record<string, string> };

// The folder a command works in, as an absolute, `~`, or `$TMPDIR` path, or undefined.
// `resolve` gives a word's one possible value, or null.
export function folder(
  sub: Located,
  trail: Trail,
  resolve: (word: string) => string | null,
): string | undefined {
  const steps = sub.wrappers.some((w) => RELOCATES.has(w)) ? null : trail;
  let moves: string[] | null = steps;
  if (sub.cmd === "git") {
    if (GIT_ELSEWHERE.some((f) => sub.flags.includes(f))) return undefined;
    if (GIT_ENV.some((k) => k in sub.env)) return undefined;
    // Options before the subcommand: -C and -c take a value.
    for (let i = 0; i < sub.words.length && sub.words[i].startsWith("-"); i++) {
      if (sub.words[i] !== "-C" && sub.words[i] !== "-c") continue;
      const to = sub.words[++i] ?? "";
      if (sub.words[i - 1] === "-C") moves = /^[/~$]/.test(to) ? [to] : moves && [...moves, to];
    }
  }
  if (!moves?.length) return undefined;
  let at = "";
  for (const m of moves) {
    const v = resolve(m);
    if (!v || /[*?[\]`{}]/.test(v)) return undefined;
    at = /^(\/|~(\/|$)|\$TMPDIR(\/|$))/.test(v) ? v : at && `${at}/${v}`;
  }
  return normalize(at);
}

function normalize(path: string): string | undefined {
  const [root, ...rest] = path.split("/");
  if (root !== "" && root !== "~" && root !== "$TMPDIR") return undefined;
  if (!path) return undefined;
  const out: string[] = [];
  for (const p of rest) {
    if (p === "" || p === ".") continue;
    if (p !== "..") out.push(p);
    // Above `~` or `$TMPDIR` the real path isn't known.
    else if (!out.pop() && root) return undefined;
  }
  return out.length ? `${root}/${out.join("/")}` : root || "/";
}
