# samevm — the specification

One tiny stack machine, implemented in six languages. Every implementation must produce
**byte-identical stdout** for the same program.

## Machine

- an unbounded stack of signed integers
- 64 memory cells, all zero at start
- a program counter, starting at instruction 0

## Program text

One instruction per line. Blank lines and lines starting with `#` are ignored.
A line ending in `:` is a label (`loop:`). Everything else is `OPCODE` or `OPCODE operand`.
Opcodes are matched in either case. Labels may be forward references.

## Instructions

| opcode | operand | effect |
| ------ | ------- | ------ |
| `PUSH n` | integer | push n |
| `LOAD a` | address 0-63 | push mem[a] |
| `STORE a` | address 0-63 | pop into mem[a] |
| `ADD` | | pop b, pop a, push a + b |
| `SUB` | | push a − b |
| `MUL` | | push a × b |
| `DIV` | | push a / b, **truncated toward zero** |
| `MOD` | | push a − trunc(a/b)·b (sign of a) |
| `DUP` | | duplicate the top |
| `DROP` | | discard the top |
| `SWAP` | | exchange the top two |
| `JMP l` | label | jump |
| `JZ l` | label | pop; jump if it is 0 |
| `JNZ l` | label | pop; jump if it is not 0 |
| `JLT l` | label | pop b, pop a; jump if a < b |
| `PRINT` | | pop, print the value and a newline |
| `HALT` | | stop, exit 0 |

## Errors

Stack underflow, a bad address, a bad opcode, a jump to an unknown label, division by zero and
running off the end of the program are all errors: **nothing more is printed to stdout**, one
line `error: <what>` goes to stderr, and the exit status is **2**.

## Numbers

Signed 64-bit. Programs in `programs/` stay well inside 2^53 so every language agrees exactly.
