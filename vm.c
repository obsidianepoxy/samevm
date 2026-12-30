/* samevm in C — C99, no dependencies. */
#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MEM_SIZE 64
#define MAX_CODE 4096
#define MAX_LABELS 512
#define STACK_SIZE 4096

typedef struct {
    char op[16];
    char arg[32];
} Instr;

static Instr code[MAX_CODE];
static int ncode;
static char label_name[MAX_LABELS][32];
static int label_pc[MAX_LABELS];
static int nlabels;

static int64_t mem[MEM_SIZE];
static int64_t stack[STACK_SIZE];
static int sp;

static void die(const char *msg) {
    fprintf(stderr, "error: %s\n", msg);
    exit(2);
}

static void push(int64_t v) {
    if (sp >= STACK_SIZE) die("stack overflow");
    stack[sp++] = v;
}

static int64_t pop(void) {
    if (sp <= 0) die("stack underflow");
    return stack[--sp];
}

static int addr_of(const char *a) {
    if (!a || !*a) die("bad address");
    char *end = NULL;
    long n = strtol(a, &end, 10);
    if (end == a || *end) die("bad address");
    if (n < 0 || n >= MEM_SIZE) die("address out of range");
    return (int)n;
}

static int label_of(const char *a) {
    for (int i = 0; i < nlabels; i++)
        if (strcmp(label_name[i], a) == 0) return label_pc[i];
    die("unknown label");
    return -1;
}

static void parse_line(char *line) {
    char *hash = strchr(line, '#');
    if (hash) *hash = 0;

    /* trim */
    while (*line && isspace((unsigned char)*line)) line++;
    size_t len = strlen(line);
    while (len > 0 && isspace((unsigned char)line[len - 1])) line[--len] = 0;
    if (len == 0) return;

    if (line[len - 1] == ':') {
        line[len - 1] = 0;
        if (nlabels >= MAX_LABELS) die("too many labels");
        snprintf(label_name[nlabels], 32, "%s", line);
        label_pc[nlabels] = ncode;
        nlabels++;
        return;
    }

    if (ncode >= MAX_CODE) die("program too long");
    Instr *in = &code[ncode++];
    char *sp2 = line;
    while (*sp2 && !isspace((unsigned char)*sp2)) sp2++;
    size_t oplen = (size_t)(sp2 - line);
    if (oplen >= sizeof in->op) oplen = sizeof in->op - 1;
    for (size_t i = 0; i < oplen; i++) in->op[i] = (char)toupper((unsigned char)line[i]);
    in->op[oplen] = 0;

    while (*sp2 && isspace((unsigned char)*sp2)) sp2++;
    snprintf(in->arg, sizeof in->arg, "%s", sp2);
}

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "usage: vm <program>\n");
        return 2;
    }

    FILE *f = fopen(argv[1], "r");
    if (!f) die("cannot open program");
    char line[512];
    while (fgets(line, sizeof line, f)) parse_line(line);
    fclose(f);

    int pc = 0;
    while (pc < ncode) {
        Instr *in = &code[pc++];
        const char *op = in->op;

        if (!strcmp(op, "PUSH")) {
            char *end = NULL;
            long long v = strtoll(in->arg, &end, 10);
            if (end == in->arg || *end) die("bad number");
            push((int64_t)v);
        } else if (!strcmp(op, "LOAD")) {
            push(mem[addr_of(in->arg)]);
        } else if (!strcmp(op, "STORE")) {
            mem[addr_of(in->arg)] = pop();
        } else if (!strcmp(op, "ADD") || !strcmp(op, "SUB") || !strcmp(op, "MUL") ||
                   !strcmp(op, "DIV") || !strcmp(op, "MOD")) {
            int64_t b = pop(), a = pop();
            if (op[0] == 'A') push(a + b);
            else if (op[0] == 'S') push(a - b);
            else if (op[0] == 'M' && op[1] == 'U') push(a * b);
            else if (op[0] == 'D') {
                if (b == 0) die("division by zero");
                push(a / b);
            } else {
                if (b == 0) die("division by zero");
                push(a % b);
            }
        } else if (!strcmp(op, "DUP")) {
            int64_t v = pop();
            push(v);
            push(v);
        } else if (!strcmp(op, "DROP")) {
            pop();
        } else if (!strcmp(op, "SWAP")) {
            int64_t b = pop(), a = pop();
            push(b);
            push(a);
        } else if (!strcmp(op, "JMP")) {
            pc = label_of(in->arg);
        } else if (!strcmp(op, "JZ")) {
            if (pop() == 0) pc = label_of(in->arg);
        } else if (!strcmp(op, "JNZ")) {
            if (pop() != 0) pc = label_of(in->arg);
        } else if (!strcmp(op, "JLT")) {
            int64_t b = pop(), a = pop();
            if (a < b) pc = label_of(in->arg);
        } else if (!strcmp(op, "PRINT")) {
            printf("%lld\n", (long long)pop());
        } else if (!strcmp(op, "HALT")) {
            break;
        } else {
            die("unknown opcode");
        }
    }
    return 0;
}
