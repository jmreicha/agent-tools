import { expect, test } from "claude-code/testing";
import { parse } from "./shell.ts";

// The folder each `git` in the command is known to run in.
const dirs = (s: string) =>
  parse(s)
    .filter((c) => c.cmd === "git")
    .map((c) => c.dir);
const cases = (table: [string, (string | undefined)[]][]) => {
  for (const [s, want] of table) expect([s, dirs(s)]).toEqual([s, want]);
};

test("git -C names the folder", () => {
  cases([
    ["git commit", [undefined]],
    ["git -C /tmp/x commit", ["/tmp/x"]],
    ["git -c a=b -C /tmp/x -C sub commit", ["/tmp/x/sub"]],
    ["git -C sub commit", [undefined]],
    ["git commit -C HEAD~1", [undefined]],
    ["git -C /tmp/../repo commit", ["/repo"]],
    ["git -C $HOME/x commit", ["~/x"]],
  ]);
});

test("cd counts only when the command can't run without it", () => {
  cases([
    ["cd /tmp/x && git commit", ["/tmp/x"]],
    ["cd /tmp/x && git add . &&\n git commit", ["/tmp/x", "/tmp/x"]],
    ["cd /tmp/x && cd sub && git commit", ["/tmp/x/sub"]],
    ["cd /tmp/x && git -C sub commit", ["/tmp/x/sub"]],
    ["cd /tmp/x || exit 1\ngit add .\ngit commit", ["/tmp/x", "/tmp/x"]],
    ["set -euo pipefail\ncd /tmp/x\ngit commit", ["/tmp/x"]],
    ["cd /tmp/x && (git add . && git commit) && git log", ["/tmp/x", "/tmp/x", "/tmp/x"]],
    // A failed cd would leave these in the session's folder.
    ["cd /tmp/x; git commit", [undefined]],
    ["cd /tmp/x\ngit commit", [undefined]],
    ["cd /tmp/x && true; git commit", [undefined]],
    ["cd /tmp/x || git commit", [undefined]],
    ["true || cd /tmp/x && git commit", [undefined]],
    ["! cd /tmp/x && git commit", [undefined]],
    ["set -e; true && cd /tmp/x; git commit", [undefined]],
  ]);
});

test("leaving the folder is noticed", () => {
  cases([
    ["cd /tmp/x && cd /repo && git commit", ["/repo"]],
    ["cd /tmp/x && cd - && git commit", [undefined]],
    ["cd /tmp/x && cd && git commit", [undefined]],
    ["cd /tmp/x && popd && git commit", [undefined]],
    ["cd /tmp/x && eval 'cd /repo' && git commit", [undefined]],
    ["cd /tmp/x || exit; cd /repo; git commit", [undefined]],
    ["(cd /tmp/x && git add .) && git commit", ["/tmp/x", undefined]],
    ["cd /tmp/x & git commit", [undefined]],
    ["cd /tmp/x | true && git commit", [undefined]],
    ["go() { cd /repo; }; cd /tmp/x && go && git commit", [undefined]],
    ["cd /tmp/x || exit; go() { git commit; }; cd /repo; go", [undefined]],
    ["if true; then cd /tmp/x || exit; fi; git commit", [undefined]],
    ["for i in 1 2; do cd /tmp/x || exit; done; git commit", [undefined]],
    ["(cd /tmp/x || exit; git add .); git commit", ["/tmp/x", undefined]],
    ["cd /tmp/x || (exit 1); git commit", [undefined]],
    ["cd /tmp/x || { echo no; exit 1; }; git commit", [undefined]],
    ["set -e; cd /tmp/x; set +e; cd /repo; git commit", [undefined]],
    ["if cd /tmp/x; then git commit; fi", [undefined]],
    ["cd /tmp/x && builtin cd /repo && git commit", ["/repo"]],
    ["cd /tmp/x && command cd /repo && git commit", ["/repo"]],
    ["sudo cd /tmp/x && git commit", [undefined]],
    ["cd /tmp/x && { cd /repo; git commit; }", [undefined]],
  ]);
});

test("variables and temp folders resolve", () => {
  cases([
    ["d=/tmp/x; cd $d && git commit", ["/tmp/x"]],
    ['S=/tmp/s; git -C "$S/repo" commit', ["/tmp/s/repo"]],
    ['d=$(mktemp -d) && cd "$d" && git commit', ["$TMPDIR/mktemp"]],
    ["cd $(mktemp -d) && git commit", ["$TMPDIR/mktemp"]],
    ["cd ${TMPDIR}/x && git commit", ["$TMPDIR/x"]],
    ["cd $TMPDIR/../../repo && git commit", [undefined]],
    ["TMPDIR=/repo; cd $TMPDIR/x && git commit", ["/repo/x"]],
    ["cd $X && git commit", [undefined]],
    ["d=$(mktemp -d); d=/repo; cd $d && git commit", [undefined]],
    ["read TMPDIR; cd $TMPDIR/x && git commit", [undefined]],
    ["cd $(mktemp -d)/../../repo && git commit", [undefined]],
    ["cd /tmp/$X && git commit", [undefined]],
    ["d=$(mktemp -d ./x.XXX); cd $d && git commit", [undefined]],
    ["for d in /tmp/a /repo; do cd $d && git commit; done", [undefined]],
  ]);
});

test("options that point git elsewhere make the folder unknown", () => {
  cases([
    ["cd /tmp/x && git --git-dir=/repo/.git commit", [undefined]],
    ["cd /tmp/x && git --work-tree /repo reset --hard", [undefined]],
    ["cd /tmp/x && GIT_DIR=/repo/.git git commit", [undefined]],
    ["export GIT_DIR=/repo/.git; cd /tmp/x && git commit", [undefined]],
    ["cd /tmp/x && env -C /repo git commit", [undefined]],
    ["cd /tmp/x && timeout 5 git commit", ["/tmp/x"]],
    ["cd /tmp/x && bash -c 'cd /repo; git commit'", [undefined]],
  ]);
});
