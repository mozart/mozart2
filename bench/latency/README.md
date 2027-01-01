# Latency of preemption

`Latency.oz` measures how long a thread keeps the VM when its calls are far
apart. It is manual tooling: its results depend on timing, so it is not part
of the test suite or of CI.

## What it measures

The VM shares itself between Oz threads in time slices of 1 ms. It can only
preempt a thread at a call, so a long native operation between two calls
(a big unification, bignum arithmetic, a builtin that builds a large value)
runs to its end. The time slice of such a thread ends at the first call after
1 ms: it should overshoot by at most one step.

`Latency.oz` runs a "hog" thread that loops on one long operation per call.
Meanwhile the main thread busy-loops on the clock. Any jump of more than
20 µs between two of its reads is time the hog had the VM. The program
reports the median and maximum of these jumps.

The long operation, of size `N`, is one of:

| Mode | Operation |
|---|---|
| `bigint` | multiply an integer of about `N` decimal digits by itself |
| `string` | `{Atom.toString A}` for an atom of `N` characters |
| `tuple` | unify two fresh tuples of `N` variables |

`bigint` gives the cleanest results: its memory is not on the VM heap, so the
garbage collector never preempts the hog. `string` and `tuple` allocate, and
the garbage collector also ends some of their time slices.

Each step must do new work. Unifying or comparing the same two structures
again costs nothing, as the VM shares them once it has found them equal.

## Running it

To compare builds (for example `master` and a branch), give their build
directories to the runner:

    bench/latency/sweep.sh build-master build

Each build directory must hold a full build: the runner compiles
`Latency.oz` with each build's own compiler. It then runs seven cases, from
14 µs to 20 ms per step, with each build in turn.

To run one case by hand:

    build/boosthost/emulator/ozemulator --home build x-oz://system/Compile.ozf \
      -q -c bench/latency/Latency.oz -o build/Latency.ozf
    build/boosthost/emulator/ozemulator --home build build/Latency.ozf bigint 30000 10

The arguments are the mode, `N`, and the number of time slices to record.

## Reading the output

    bigint N=30000 step=493us slice median=1454us max=1490us (hog steps 30)

- `step`: the cost of one operation, measured before the hog starts.
- `slice median` and `max`: how long the hog kept the VM each time. They
  should be about 1 ms, or one step when a step is longer than that.
- `hog steps`: how many operations the hog did in total. It shows how much
  CPU time the hog got, and catches steps that are not as long as `step`
  says.

The cost of the operations varies between runs by about 10%, and the
slices with it.

## Reference results

Medians on a 4-core laptop, December 2026. "Countdown" is a rejected design,
in which the VM thread read the clock once in 64 calls.

| Step | master | Countdown | Global ticker (now) |
|---|---|---|---|
| bigint, 14 µs | 1.0 ms | 1.3 ms | 1.0 ms |
| bigint, 0.5 ms | 1.0 ms | 15.1 ms | 1.5 ms |
| bigint, 3.3 ms | 3.2 ms | 99.8 ms | 3.2 ms |
| bigint, 21 ms | 20.8 ms | 613 ms | 21.8 ms |
