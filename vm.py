#!/usr/bin/env python3
"""samevm in Python — the reference implementation."""
import sys

MEM_SIZE = 64


class VMError(Exception):
    pass


def parse(text):
    labels, code = {}, []
    for raw in text.splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        if line.endswith(":"):
            labels[line[:-1].strip()] = len(code)
            continue
        parts = line.split()
        code.append((parts[0].upper(), parts[1] if len(parts) > 1 else None))
    return code, labels


def tdiv(a, b):
    if b == 0:
        raise VMError("division by zero")
    q = abs(a) // abs(b)
    return -q if (a < 0) != (b < 0) else q


def run(code, labels):
    stack, mem, pc = [], [0] * MEM_SIZE, 0
    out = []
    while pc < len(code):
        op, arg = code[pc]
        pc += 1

        if op == "PUSH":
            stack.append(int(arg))
        elif op == "LOAD":
            stack.append(mem[addr(arg)])
        elif op == "STORE":
            mem[addr(arg)] = pop(stack)
        elif op in ("ADD", "SUB", "MUL", "DIV", "MOD"):
            b, a = pop(stack), pop(stack)
            if op == "ADD":
                stack.append(a + b)
            elif op == "SUB":
                stack.append(a - b)
            elif op == "MUL":
                stack.append(a * b)
            elif op == "DIV":
                stack.append(tdiv(a, b))
            else:
                stack.append(a - tdiv(a, b) * b)
        elif op == "DUP":
            v = pop(stack)
            stack += [v, v]
        elif op == "DROP":
            pop(stack)
        elif op == "SWAP":
            b, a = pop(stack), pop(stack)
            stack += [b, a]
        elif op in ("JMP", "JZ", "JNZ", "JLT"):
            if op == "JLT":
                b, a = pop(stack), pop(stack)
                if a < b:
                    pc = label(arg, labels)
            elif op == "JZ":
                if pop(stack) == 0:
                    pc = label(arg, labels)
            elif op == "JNZ":
                if pop(stack) != 0:
                    pc = label(arg, labels)
            else:
                pc = label(arg, labels)
        elif op == "PRINT":
            out.append(str(pop(stack)))
        elif op == "HALT":
            break
        else:
            raise VMError("unknown opcode " + op)
    return out


def addr(a):
    try:
        n = int(a)
    except (TypeError, ValueError):
        raise VMError("bad address " + str(a))
    if not 0 <= n < MEM_SIZE:
        raise VMError("address out of range")
    return n


def label(a, labels):
    if a not in labels:
        raise VMError("unknown label " + str(a))
    return labels[a]


def pop(stack):
    if not stack:
        raise VMError("stack underflow")
    return stack.pop()


def main(argv):
    if len(argv) != 2:
        sys.stderr.write("usage: vm.py <program>\n")
        return 2
    try:
        with open(argv[1], encoding="utf-8") as f:
            code, labels = parse(f.read())
        out = run(code, labels)
    except VMError as e:
        sys.stderr.write("error: %s\n" % e)
        return 2
    except OSError as e:
        sys.stderr.write("error: %s\n" % e)
        return 2
    sys.stdout.write("".join(s + "\n" for s in out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
