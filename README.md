# samevm

One tiny stack machine, **six implementations**, and a referee that proves they agree byte for byte.

| language | file | how it runs |
| -------- | ---- | ----------- |
| C | `vm.c` | `cc -std=c99 -O2 -o bin/vm vm.c` |
| Python | `vm.py` | `python3 vm.py prog.vm` |
| JavaScript | `vm.js` | `node vm.js prog.vm` |
| TypeScript | `vm.ts` | `tsc` → `node build/vm.js prog.vm` |
| Ruby | `vm.rb` | `ruby vm.rb prog.vm` |
| Bash | `vm.sh` | `bash vm.sh prog.vm` |

```
make test        # builds the C and TS ones, then runs ./run.sh
```

`run.sh` runs all 15 programs in `programs/` through every implementation and compares stdout with
`expected/*.out` (and the exit code: `2` for the `error-*` programs). Any disagreement fails the build.

## The machine

`SPEC.md` is the whole thing: a stack of signed integers, 64 memory cells, 17 opcodes, labels,
`PRINT` and `HALT`. The interesting corners are pinned down so six languages cannot drift apart:

- `DIV` truncates toward zero — not floor division (`-7 / 2` is `-3`, not `-4`)
- `MOD` takes the sign of the dividend (`-7 % 2` is `-1`)
- errors (underflow, bad address, division by zero, unknown label) exit `2` with one line on stderr

## Programs

`hello`, `arith`, `neg` (negative division), `loop` (1..10), `fib` (fib 10), `gcd`, `fact` (5!),
`mem` (store/load/swap/dup/drop), `jz` (conditional jumps), `table` (3×3), `big` (2^40), and four
`error-*` programs that must fail the same way in every language.

## License

MIT
