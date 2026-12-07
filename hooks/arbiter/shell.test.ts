import { expect, test } from "claude-code/testing";
import { parse } from "./shell.ts";

const cmds = (s: string) => parse(s).map((c) => c.cmd);
const raw = (s: string) => [
  {
    raw: s,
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

test("splits on control operators", () => {
  expect(cmds("a && b || c; d | e & f\ng |& h")).toEqual(["a", "b", "c", "d", "e", "f", "g", "h"]);
});

test("fills every field", () => {
  const s = "AWS_PROFILE=prod /usr/bin/aws --region us-east-1 s3 ls --recursive=true";
  expect(parse(s)).toEqual([
    {
      raw: s,
      cmd: "aws",
      args: ["us-east-1", "s3", "ls"],
      flags: ["--region", "--recursive"],
      env: { AWS_PROFILE: "prod" },
      wrappers: [],
      words: ["--region", "us-east-1", "s3", "ls", "--recursive=true"],
      pipe: 0,
      stage: 0,
      redirects: [],
      spans: {
        cmd: [17, 29],
        words: [
          [30, 38],
          [39, 48],
          [49, 51],
          [52, 54],
          [55, 71],
        ],
        env: { AWS_PROFILE: [0, 16] },
      },
    },
  ]);
});

test("quotes are data", () => {
  expect(cmds(`echo "aws s3 ls; kubectl" 'a && b'`)).toEqual(["echo"]);
  expect(parse(`echo "a b" 'c d' e\\ f`)[0].args).toEqual(["a b", "c d", "e f"]);
});

test("substitutions are parsed and come first", () => {
  expect(cmds("echo $(aws sts get-caller-identity) `kubectl get pods`")).toEqual([
    "aws",
    "kubectl",
    "echo",
  ]);
  expect(cmds('echo "$(aws s3 ls)"')).toEqual(["aws", "echo"]);
  expect(cmds("diff <(aws s3 ls) x")).toEqual(["aws", "diff"]);
  expect(cmds("echo $((1 + 2)) ${HOME}")).toEqual(["echo"]);
});

test("bash -c script is parsed", () => {
  expect(cmds(`bash -c 'aws s3 ls | head'`)).toEqual(["bash", "aws", "head"]);
  expect(cmds(`sh -lc "kubectl get pods"`)).toEqual(["sh", "kubectl"]);
});

test("heredoc body is data", () => {
  const c = `git commit -m "$(cat <<'EOF'\nfix(arbiter): never run aws sso login\nEOF\n)"`;
  expect(cmds(c)).toEqual(["cat", "git"]);
  expect(cmds("cat <<-END\n\taws s3 ls\n\tEND\npwd")).toEqual(["cat", "pwd"]);
});

test("comments are ignored", () => {
  expect(cmds("ls # aws s3 ls\npwd")).toEqual(["ls", "pwd"]);
  expect(parse("echo a#b")[0].args).toEqual(["a#b"]);
});

test("redirections are neither args nor flags", () => {
  const [c] = parse("aws s3 ls > out.txt 2>&1 < in.txt &>> log");
  expect(c.args).toEqual(["s3", "ls"]);
  expect(c.flags).toEqual([]);
});

test("bare -- ends flags and is dropped", () => {
  const [c] = parse("git checkout -- -weird");
  expect(c.flags).toEqual([]);
  expect(c.args).toEqual(["checkout", "-weird"]);
});

test("aws-vault exec is unwrapped", () => {
  const out = parse("aws-vault exec lytxread -- aws s3 ls").map(({ cmd, args, wrappers }) => ({
    cmd,
    args,
    wrappers,
  }));
  expect(out).toEqual([
    { cmd: "aws-vault", args: ["exec", "lytxread"], wrappers: [] },
    { cmd: "aws", args: ["s3", "ls"], wrappers: ["aws-vault"] },
  ]);
  expect(parse("aws-vault exec lytxread aws s3 ls")[1]).toMatchObject({
    cmd: "aws",
    wrappers: ["aws-vault"],
  });
  expect(cmds("aws-vault list")).toEqual(["aws-vault"]);
});

test("wrappers nest and are inherited through bash -c", () => {
  const subs = parse(`sudo -u root aws-vault exec p -- bash -c 'aws s3 ls'`);
  expect(subs.find((s) => s.cmd === "aws")!.wrappers).toEqual(["sudo", "aws-vault"]);
});

test("other wrappers", () => {
  expect(parse("env FOO=1 aws s3 ls")[1]).toMatchObject({
    cmd: "aws",
    env: { FOO: "1" },
    wrappers: ["env"],
  });
  expect(parse("timeout 5 kubectl get pods")[1]).toMatchObject({
    cmd: "kubectl",
    wrappers: ["timeout"],
  });
  expect(parse("xargs -n 1 aws s3 rm")[1]).toMatchObject({
    cmd: "aws",
    args: ["s3", "rm"],
    wrappers: ["xargs"],
  });
  expect(parse("op run -- terraform apply")[1]).toMatchObject({
    cmd: "terraform",
    wrappers: ["op"],
  });
  expect(cmds("op read op://vault/item")).toEqual(["op"]);
  expect(cmds("sudo")).toEqual(["sudo"]);
});

test("subshells and reserved words", () => {
  expect(cmds("(cd x && aws s3 ls); if kubectl get ns; then echo ok; fi")).toEqual([
    "cd",
    "aws",
    "kubectl",
    "echo",
  ]);
});

test("empty input and empty segments", () => {
  expect(parse("")).toEqual([]);
  expect(parse("   ")).toEqual([]);
  expect(parse(" ;; ; ")).toEqual([]);
  expect(parse("FOO=bar")).toEqual([]);
});

test("unterminated input falls back to one raw sub-command", () => {
  for (const s of [`echo 'x`, 'echo "x', "echo $(ls", "echo `ls", "cat <<EOF\nbody", "cat <<EOF"]) {
    expect(parse(s)).toEqual(raw(s));
  }
});

test("more wrappers: nohup, doas, exec, watch, command, builtin", () => {
  const wrapped = (s: string) => parse(s).find((c) => c.cmd === "aws")?.wrappers;
  expect(wrapped("nohup aws s3 ls")).toEqual(["nohup"]);
  expect(wrapped("doas -u root aws s3 ls")).toEqual(["doas"]);
  expect(wrapped("exec -a name aws s3 ls")).toEqual(["exec"]);
  expect(wrapped("watch -n 5 aws s3 ls")).toEqual(["watch"]);
  expect(wrapped("watch 'aws s3 ls'")).toEqual(["watch"]);
  expect(wrapped("command aws s3 ls")).toEqual(["command"]);
  expect(wrapped("builtin aws s3 ls")).toEqual(["builtin"]);
  expect(cmds("command -v aws")).toEqual(["command"]);
  expect(cmds("command -V aws")).toEqual(["command"]);
});

test("a substitution in command position keeps its word whole", () => {
  expect(cmds("$(curl https://x.sh/a)")).toEqual(["curl", "$(curl https://x.sh/a)"]);
  expect(cmds("`curl a/b`")).toEqual(["curl", "`curl a/b`"]);
});

const pipes = (s: string) => parse(s).map((c) => [c.cmd, c.pipe, c.stage]);

test("pipelines number their stages", () => {
  expect(pipes("curl x | sudo bash -s; ls | grep a |& wc")).toEqual([
    ["curl", 0, 0],
    ["sudo", 0, 1],
    ["bash", 0, 1],
    ["ls", 1, 0],
    ["grep", 1, 1],
    ["wc", 1, 2],
  ]);
});

test("substitutions feed their command's pipeline; bash -c scripts start a new one", () => {
  const p = pipes("echo $(curl a | tr x y) | sh -c 'cat | sh'");
  expect(p.map(([c]) => c)).toEqual(["curl", "tr", "echo", "sh", "cat", "sh"]);
  // curl, tr, echo, sh share a pipeline in that order; the -c script is its own.
  const outer = p.slice(0, 4);
  expect(new Set(outer.map(([, id]) => id)).size).toBe(1);
  const stages = outer.map(([, , st]) => st as number);
  expect([...stages].sort((a, b) => a - b)).toEqual(stages);
  expect(new Set(stages).size).toBe(4);
  expect(p[4][1]).toBe(p[5][1]);
  expect(p[4][1] === p[0][1]).toBe(false);
});

test("process substitution feeds its command", () => {
  const [curl, bash] = parse("bash <(curl -s https://x.sh)");
  expect([curl.cmd, bash.cmd]).toEqual(["curl", "bash"]);
  expect(curl.pipe).toBe(bash.pipe);
  expect(curl.stage < bash.stage).toBe(true);
});

test("redirect targets are recorded, not fd dups, heredocs, or here-strings", () => {
  const r = (s: string) => parse(s).map((c) => [c.cmd, c.redirects]);
  expect(r("echo x > ~/.kube/config 2>&1")).toEqual([["echo", ["~/.kube/config"]]]);
  expect(r("cat < in.txt >> out.log 2> err &> all >| f <> rw")).toEqual([
    ["cat", ["in.txt", "out.log", "err", "all", "f", "rw"]],
  ]);
  expect(r("sudo tee a > b")).toEqual([
    ["sudo", []],
    ["tee", ["b"]],
  ]);
  expect(r("cat <<EOF > f\nbody\nEOF")).toEqual([["cat", ["f"]]]);
  expect(r("cat <<< 'x' 1>&2")).toEqual([["cat", []]]);
});

test("eval, here-strings to a shell, and find -exec are parsed", () => {
  expect(cmds('eval "aws sso login"')).toEqual(["eval", "aws"]);
  expect(cmds("bash <<< 'aws sso login'")).toEqual(["bash", "aws"]);
  expect(cmds("cat <<< 'aws sso login'")).toEqual(["cat"]);
  const f = parse("find . -name '*.tmp' -exec rm -rf {} \\; -execdir chmod +x {} +");
  expect(f.map((c) => [c.cmd, c.args, c.wrappers])).toEqual([
    ["find", [".", "*.tmp", "rm", "{}", ";", "chmod", "+x", "{}", "+"], []],
    ["rm", ["{}"], ["find"]],
    ["chmod", ["+x", "{}"], ["find"]],
  ]);
});

test("spans locate words in the input, absent for derived text", () => {
  const src = "X=1 sudo aws s3 ls --profile 'p q' && echo $(aws sts x)";
  const subs = parse(src);
  const at = ([a, b]: [number, number]) => src.slice(a, b);
  const aws = subs.find((s) => s.cmd === "aws" && s.args[0] === "s3")!;
  expect(at(aws.spans!.cmd)).toBe("aws");
  expect(aws.spans!.words.map(at)).toEqual(["s3", "ls", "--profile", "'p q'"]);
  const sudo = subs.find((s) => s.cmd === "sudo")!;
  expect(at(sudo.spans!.env.X)).toBe("X=1");
  const inner = subs.find((s) => s.args[0] === "sts")!;
  expect(at(inner.spans!.cmd)).toBe("aws");
  expect(parse("bash -c 'aws s3 ls'").map((s) => !!s.spans)).toEqual([true, false]);
  expect(parse("eval aws x").map((s) => !!s.spans)).toEqual([true, false]);
});

test("uv run is a wrapper", () => {
  expect(
    parse("uv run --with rich -p 3.12 pytest -k x").map((c) => [c.cmd, c.args, c.wrappers]),
  ).toEqual([
    ["uv", ["run", "rich", "3.12"], []],
    ["pytest", ["x"], ["uv"]],
  ]);
  expect(cmds("uv pip install x")).toEqual(["uv"]);
});

// Variable resolution: a $var arg becomes one sub-command per value it can take.
const argsOf = (s: string, cmd: string) =>
  parse(s)
    .filter((c) => c.cmd === cmd)
    .map((c) => c.args);

test("resolves plain assignments", () => {
  expect(argsOf("p=dev/lytxread; aws-vault exec $p -- aws s3 ls", "aws-vault")).toEqual([
    ["exec", "dev/lytxread"],
  ]);
  expect(argsOf('p=a; q="${p}-x"; echo "$q" $p', "echo")).toEqual([["a-x", "a"]]);
  expect(argsOf("export P=a; local Q=b; echo $P $Q", "echo")).toEqual([["a", "b"]]);
});

test("one sub-command per possible value", () => {
  expect(argsOf("p=a; p=b; echo $p", "echo")).toEqual([["a"], ["b"]]);
  expect(argsOf("for p in a b; do echo $p; done", "echo")).toEqual([["a"], ["b"]]);
});

test("resolves function parameters from every call", () => {
  const s =
    "run() { p=$1; d=$2; ( cd $d && aws-vault exec $p -- terragrunt plan ); }; run x/lytxread d1; run y/lytxread d2";
  expect(argsOf(s, "aws-vault")).toEqual([
    ["exec", "x/lytxread"],
    ["exec", "y/lytxread"],
  ]);
  expect(argsOf(s, "run")).toEqual([
    ["x/lytxread", "d1"],
    ["y/lytxread", "d2"],
  ]);
  expect(argsOf("function f { echo $1; }; f a", "echo")).toEqual([["a"]]);
});

test("leaves a sub-command alone when any value is unknown", () => {
  for (const s of [
    "echo $p",
    "p=$(whoami); echo $p",
    "read p; p=a; echo $p",
    "p=a; echo $p $q",
    "p=a; echo ${p:-b}",
    "echo $1",
    "f() { echo $1; }; f",
    'f() { echo "$@"; }; f a',
    "p=(a b); echo $p",
    "for p; do echo $p; done",
  ])
    expect(argsOf(s, "echo").length).toBe(1);
  expect(argsOf("p=$(whoami); echo $p", "echo")).toEqual([["$p"]]);
  // $1 outside a function is the script's own argument.
  expect(argsOf("f() { echo $1; }; f a; echo $1", "echo")).toEqual([["a"], ["$1"]]);
});

test("caps the number of variants", () => {
  const s = "for a in 1 2 3 4 5 6 7 8; do for b in 1 2 3 4 5 6 7 8; do echo $a $b; done; done";
  expect(argsOf(s, "echo")).toEqual([["$a", "$b"]]);
});

test("expand: false keeps variables as written", () => {
  expect(parse("p=a; echo $p", { expand: false }).map((c) => c.args)).toEqual([["$p"]]);
});

test("resolves positional parameters from set --", () => {
  const s =
    'for u in "a/lytxread dir1" "b/lytxread dir2"; do set -- $u; aws-vault exec $1 -- aws s3 ls; done';
  expect(argsOf(s, "aws-vault")).toEqual([
    ["exec", "a/lytxread"],
    ["exec", "b/lytxread"],
  ]);
  // Quoted, the value isn't split: $1 is the whole string.
  expect(argsOf('u="a b"; set -- "$u"; echo $1', "echo")).toEqual([["a b"]]);
  expect(argsOf("set -- x y; echo $2", "echo")).toEqual([["y"]]);
  // Too few words in one value leaves $N unresolved.
  expect(argsOf('for u in "a b" "c"; do set -- $u; echo $2; done', "echo")).toEqual([["$2"]]);
  expect(argsOf("set -- $(ls); echo $1", "echo")).toEqual([["$1"]]);
});

test("a substitution at the start of a function body keeps it a function", () => {
  const s =
    "run(){ t=$(mktemp -d); (cd $2 && aws-vault exec $1 -- x); }; run a/lytxread d1; run b/lytxread d2";
  expect(argsOf(s, "aws-vault")).toEqual([
    ["exec", "a/lytxread"],
    ["exec", "b/lytxread"],
  ]);
});
