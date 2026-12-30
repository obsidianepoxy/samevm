#!/usr/bin/env ruby
# samevm in Ruby — no gems.
MEM_SIZE = 64

class VMError < StandardError; end

def parse(text)
  labels = {}
  code = []
  text.each_line do |raw|
    line = raw.split('#', 2)[0].to_s.strip
    next if line.empty?
    if line.end_with?(':')
      labels[line[0...-1].strip] = code.length
      next
    end
    parts = line.split
    code << [parts[0].upcase, parts[1].to_s]
  end
  [code, labels]
end

def tdiv(a, b)
  raise VMError, 'division by zero' if b == 0
  q = a.abs / b.abs
  (a < 0) ^ (b < 0) ? -q : q
end

def run(code, labels)
  stack = []
  mem = Array.new(MEM_SIZE, 0)
  out = []
  pc = 0

  pop = lambda do
    raise VMError, 'stack underflow' if stack.empty?
    stack.pop
  end

  addr = lambda do |a|
    raise VMError, 'bad address' unless a.is_a?(String) && a.match?(/\A-?\d+\z/)
    n = a.to_i
    raise VMError, 'address out of range' if n < 0 || n >= MEM_SIZE
    n
  end

  label = lambda do |a|
    raise VMError, 'unknown label' unless labels.key?(a)
    labels[a]
  end

  while pc < code.length
    op, arg = code[pc]
    pc += 1

    case op
    when 'PUSH'
      raise VMError, 'bad number' unless arg.match?(/\A-?\d+\z/)
      stack.push(arg.to_i)
    when 'LOAD' then stack.push(mem[addr.call(arg)])
    when 'STORE' then mem[addr.call(arg)] = pop.call
    when 'ADD' then b = pop.call; a = pop.call; stack.push(a + b)
    when 'SUB' then b = pop.call; a = pop.call; stack.push(a - b)
    when 'MUL' then b = pop.call; a = pop.call; stack.push(a * b)
    when 'DIV' then b = pop.call; a = pop.call; stack.push(tdiv(a, b))
    when 'MOD' then b = pop.call; a = pop.call; stack.push(a - tdiv(a, b) * b)
    when 'DUP' then v = pop.call; stack.push(v, v)
    when 'DROP' then pop.call
    when 'SWAP' then b = pop.call; a = pop.call; stack.push(b, a)
    when 'JMP' then pc = label.call(arg)
    when 'JZ' then pc = label.call(arg) if pop.call == 0
    when 'JNZ' then pc = label.call(arg) if pop.call != 0
    when 'JLT'
      b = pop.call
      a = pop.call
      pc = label.call(arg) if a < b
    when 'PRINT' then out << pop.call.to_s
    when 'HALT' then break
    else raise VMError, "unknown opcode #{op}"
    end
  end
  out
end

file = ARGV[0]
if file.nil?
  warn 'usage: vm.rb <program>'
  exit 2
end

begin
  code, labels = parse(File.read(file))
  out = run(code, labels)
  out.each { |s| puts s }
  exit 0
rescue VMError => e
  warn "error: #{e.message}"
  exit 2
rescue SystemCallError
  warn 'error: cannot open program'
  exit 2
end
