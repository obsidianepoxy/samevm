#!/usr/bin/env node
// samevm in TypeScript — same program, typed.
import * as fs from "fs";

const MEM_SIZE = 64;

interface Instr { op: string; arg: string; }

class VMError extends Error {}

function parse(text: string): { code: Instr[]; labels: Map<string, number> } {
  const labels = new Map<string, number>();
  const code: Instr[] = [];
  for (const raw of text.split("\n")) {
    const line = raw.split("#")[0].trim();
    if (!line) continue;
    if (line.endsWith(":")) { labels.set(line.slice(0, -1).trim(), code.length); continue; }
    const parts = line.split(/\s+/);
    code.push({ op: parts[0].toUpperCase(), arg: parts.length > 1 ? parts[1] : "" });
  }
  return { code, labels };
}

function tdiv(a: number, b: number): number {
  if (b === 0) throw new VMError("division by zero");
  return Math.trunc(a / b);
}

function run(code: Instr[], labels: Map<string, number>): string[] {
  const stack: number[] = [];
  const mem: number[] = new Array<number>(MEM_SIZE).fill(0);
  const out: string[] = [];
  let pc = 0;

  const pop = (): number => { if (!stack.length) throw new VMError("stack underflow"); return stack.pop() as number; };
  const addr = (a: string): number => {
    const n = Number(a);
    if (!Number.isInteger(n)) throw new VMError("bad address");
    if (n < 0 || n >= MEM_SIZE) throw new VMError("address out of range");
    return n;
  };
  const label = (a: string): number => {
    const at = labels.get(a);
    if (at === undefined) throw new VMError("unknown label");
    return at;
  };

  while (pc < code.length) {
    const { op, arg } = code[pc++];
    switch (op) {
      case "PUSH": { const n = Number(arg); if (!Number.isInteger(n)) throw new VMError("bad number"); stack.push(n); break; }
      case "LOAD": stack.push(mem[addr(arg)]); break;
      case "STORE": mem[addr(arg)] = pop(); break;
      case "ADD": { const b = pop(), a = pop(); stack.push(a + b); break; }
      case "SUB": { const b = pop(), a = pop(); stack.push(a - b); break; }
      case "MUL": { const b = pop(), a = pop(); stack.push(a * b); break; }
      case "DIV": { const b = pop(), a = pop(); stack.push(tdiv(a, b)); break; }
      case "MOD": { const b = pop(), a = pop(); stack.push(a - tdiv(a, b) * b); break; }
      case "DUP": { const v = pop(); stack.push(v, v); break; }
      case "DROP": pop(); break;
      case "SWAP": { const b = pop(), a = pop(); stack.push(b, a); break; }
      case "JMP": pc = label(arg); break;
      case "JZ": if (pop() === 0) pc = label(arg); break;
      case "JNZ": if (pop() !== 0) pc = label(arg); break;
      case "JLT": { const b = pop(), a = pop(); if (a < b) pc = label(arg); break; }
      case "PRINT": out.push(String(pop())); break;
      case "HALT": return out;
      default: throw new VMError("unknown opcode " + op);
    }
  }
  return out;
}

function main(): number {
  const file = process.argv[2];
  if (!file) { process.stderr.write("usage: vm.ts <program>\n"); return 2; }
  try {
    const { code, labels } = parse(fs.readFileSync(file, "utf8"));
    const out = run(code, labels);
    process.stdout.write(out.map((s) => s + "\n").join(""));
    return 0;
  } catch (e) {
    process.stderr.write("error: " + (e as Error).message + "\n");
    return 2;
  }
}

process.exitCode = main();
