---
title: "Joetoo Announce, Act, Report (AAR)"
subtitle: "Developer manual for script_header_joetoo (release candidate)"
---
<!-- Copyright 2026 Joseph Brendler; SPDX-License-Identifier: GPL-3.0-or-later -->

# 1. Introduction

The Announce, Act, Report idiom tells the user what is about to happen, does it,
and then says how it went. AAR keeps two questions apart:

1. Did the **action** succeed?
2. Did the **report** of it succeed?

A completed action must not be repeated merely because its report failed.

## The explicit form and the consolidated form

```sh
j_msg "-$notice" -n -p -- "Check access"
rc=0; test -r "$file" || rc=$?
handle_result "$rc" || :
# End of commands

```

```sh
j_aar --no-after "$notice" "Check access" test -r "$file" || :
# End of commands

```

Use `j_aar` when one command or function is the action. Call `handle_result` or
`right_status` yourself when your code must run the action on its own terms.

# 2. Architecture

| Function | Responsibility |
|:------------------|:---------------------------------------------|
| `j_aar` | Announce, run the action once, choose a reporter, publish |
| `handle_result` | Emit descriptive text, then call `right_status` |
| `right_status` | Build, position and emit the status indicator |
| `decode_right_status` | Explain a report mask and its detail bits |
| `j_msg` | Severity-aware messaging and logging |
| `emit` | Underlying output and log delivery |

## Execution flow and entry points

![Entry points and execution flow](j_aar-execution-flow.png){height=6.6in}

You can enter the flow by calling `j_aar`, `handle_result`, `right_status` or
`decode_right_status`. Invalid input skips the rendering steps and is reported
in the result mask. `j_aar` rejects misuse before any action runs.

## Guarantees and ownership

- A valid `j_aar` call runs its action exactly once, even if an announcement
  fails. This assumes the action returns normally.
- The action status is saved before any reporting begins.
- Only the outermost call diagnoses, so diagnostics are not repeated.
- Results are shared shell variables, valid until the owner's next call.
  Synchronous nesting is supported; signal traps and concurrency are not.

# 3. Reporting policy

## Four kinds of status

| Result | Meaning |
|:--------------|:------------------------------------------------|
| Action status | Exact return of the surveilled command |
| Aggregate | Shell return of `j_aar` |
| Report mask | One byte (bits 0 to 7), returned by the reporter |
| Detail | Bits 8 to 11, published in a variable, never returned |

The aggregate is the action status if that is nonzero. Otherwise it is 1 if an
announcement or the primary report failed, else 0. Misuse returns 2. Test
`aar_action_rc` for emptiness to tell misuse from a command that returned 2.

## The common bitmask design

Every member of the family uses one layout. The **returned byte** holds the
mask. The **detail variable** holds bits that do not overlap it, so the two
can be combined with bitwise OR without translation:

```sh
full=$(( hr_ret | hr_detail ))
# End of commands

```

In the table, **S** means the function detects the condition itself and **I**
means it inherits it from a function it calls.

| Bit | Value | Condition | `right_status` | `handle_result` | `j_aar` |
|---:|---:|:-------------------------|:---:|:---:|:---:|
| 0 | 1 | Action status nonzero | S | S | I |
| 1 | 2 | No usable indicator | S | I | I |
| 2 | 4 | Invalid action status | S | S | |
| 3 | 8 | Unicode asset missing, ASCII used | S | I | I |
| 4 | 16 | Log destination unavailable | S | I | I |
| 5 | 32 | Width or cursor positioning failed | S | I | I |
| 6 | 64 | Invalid severity | S | S | |
| 7 | 128 | Text or indicator emission failed | S | S | I |

`j_aar` validates its severity itself and rejects a bad value as misuse, and
it always passes a real action status. So bits 2 and 6 do not normally appear
in `aar_report_ret`.

| Bit | Value | Detail condition | Set by |
|---:|---:|:-----------------------------|:---------------------------|
| 8 | 256 | Descriptive text delivery failed | `handle_result` |
| 9 | 512 | Indicator delivery failed | `right_status` |
| 10 | 1024 | Reporter action bit disagreed | `handle_result`, `j_aar` |
| 11 | 2048 | Diagnostic delivery failed | any diagnosing call |

`decode_right_status` detects no reporting condition of its own in the mask.
It explains the mask and detail you supply, and returns the mask unchanged.
Its `drs_detail` is 2048 only if writing the explanation failed.

## Published results

### `j_aar`

| Variable | Content |
|:---------------------|:------------------------------------------------|
| `aar_ret` | Aggregate, same as the shell return |
| `aar_action_rc` | Exact action status; empty on misuse |
| `aar_expected_rc` | Expected action bit, 0 or 1; empty on misuse |
| `aar_report_ret` | Mask from the chosen reporter; 0 on misuse |
| `aar_report_fault` | 1 for an unexpected mask or disagreement, else 0; empty on misuse |
| `aar_announce_rc` | Opening announcement status; empty if skipped |
| `aar_result_line_rc` | Result line status; empty if skipped |
| `aar_detail` | Detail bits; 0 on misuse |

`aar_report_fault` is the string 0 or 1, not a pseudo-boolean. Test it
numerically. Announcement failures are not part of it.

### `handle_result`

| Variable | Content |
|:----------------|:-----------------------------------------------------|
| `hr_ret` | Combined mask, same as the shell return |
| `hr_action_rc` | Status you supplied; empty if invalid |
| `hr_rs_ret` | Raw mask returned by `right_status` |
| `hr_text_rc` | Text emission status; empty if skipped |
| `hr_detail` | Detail bits |

### `right_status` and `decode_right_status`

| Variable | Content |
|:-------------|:--------------------------------------------------------|
| `rs_ret` | Indicator mask, same as the shell return |
| `rs_detail` | Detail bits |
| `drs_ret` | Supplied mask; 1 on invalid input or reentry |
| `drs_detail` | 0, or 2048 if the explanation could not be written |

A direct `right_status` call leaves earlier `hr_*` values in place, and an
indicator-only `j_aar` call does too. Do not read them as current.

## The emit mask is a different contract

`emit` returns its own four bits: 1 unwritable log, 2 stdout failure, 4 stderr
failure, 8 log filtering or write failure. Do not OR them into an AAR mask.
`handle_result` maps a failed text emission to bit 7 and detail bit 8.

## Choosing what to do

| Situation | Caller decision |
|:---------------------------------|:-------------------------------------|
| Expected negative test | Take the alternate path |
| Recoverable action failure | Restore state, retry only if safe |
| Fatal action failure | Explain, clean up and stop |
| Report failed, action succeeded | Keep the outcome; do not repeat |
| Required audit record missing | Escalate by an independent route |
| Diagnostic delivery failed | Record it; do not diagnose it again |

# 4. Usage

## Initialization and help

```sh
: "${JOETOO_HEADER_DIR:=/usr/sbin}"
. "${JOETOO_HEADER_DIR%/}/script_header_joetoo"
# End of commands

```

Set `JOETOO_HEADER_DIR` before sourcing to test another complete header tree.
Severity constants are `emerg=0`, `alert=1`, `crit=2`, `err=3`, `warn=4`,
`notice=5`, `info=6` and `debug=7`. Each of the four AAR functions accepts `-h` or
`--help` alone, which preserves earlier results. `summarize_header [PATTERN]`
lists functions and their notes.

## `j_aar`

```text
j_aar [OPTIONS] LEVEL LABEL COMMAND [ARGS...]
```

| Option pair | Default |
|:----------------------------------|:------------------|
| `--before` / `--no-before` | before |
| `--after` / `--no-after` | after |
| `--descriptive` / `--no-descriptive` | descriptive |
| `--diagnose` / `--no-diagnose` | no diagnostics |

| Layout | Use it when |
|:---------------------|:------------------------------------------------|
| `--no-after` | The action is quiet; result closes the same line |
| Both (default) | The action prints; a result line follows output |
| `--no-before` | You want a retrospective report only |

Disabling both announcements, or giving both choices of a pair, is misuse.
The wrapper does not silence the action. Arguments are passed literally, with
no `eval`. Set `aar_ok_msg` and `aar_err_msg` to customize descriptive text.

## Direct functions

```text
handle_result [--diagnose|--no-diagnose] STATUS [OK [FAIL [LEVEL]]]
right_status  [--diagnose|--no-diagnose] STATUS [LEVEL]
decode_right_status [MASK [--detail DETAIL]]
```

Status is a whole number from 0 to 255. Severity defaults to notice. Empty
text selects the defaults. Pass the quoted value `"$no_msg"` to omit text.

```sh
rc=0; cp -- "$src" "$dst" || rc=$?
handle_result "$rc" "copied" "copy failed" "$info" || :
# End of commands

```

`--diagnose` explains unexpected faults only. An ordinary failed action
(mask 1) produces no explanation. Call the decoder if you want one.

# 5. Use cases

## A readability test

```sh
rc=0
j_aar --no-after "$notice" "Check access" test -r "$file" || rc=$?
action=$aar_action_rc mask=$aar_report_ret detail=$aar_detail
# End of commands

```

| Situation | rc | action | mask | detail |
|:---------------------------------|---:|---:|---:|---:|
| Readable, report delivered | 0 | 0 | 0 | 0 |
| Not readable, report delivered | 1 | 1 | 1 | 0 |
| Readable, descriptive text failed | 1 | 0 | 128 | 256 |
| Not readable, and text failed | 1 | 1 | 129 | 256 |
| Readable, opening announcement failed | 1 | 0 | 0 | 0 |

## Indicator only

```sh
j_aar --no-after --no-descriptive "$notice" "Check $file" \
    test -e "$file" || :
# End of commands

```

## Several files, with a summary

```sh
failed=0
for item in "$@"; do
    j_aar "$notice" "List $item" ls -ld -- "$item" || failed=1
done
printf 'Any failure: %s\n' "$failed"
# End of commands

```

## Service maintenance

```sh
rc=0
j_aar "$notice" "Stop service" rc-service "$svc" stop || rc=$?
if [ "$aar_action_rc" -ne 0 ]; then
    printf 'Service %s did not stop\n' "$svc" >&2
elif [ "$rc" -ne 0 ]; then
    printf 'Service %s stopped, but reporting failed\n' "$svc" >&2
fi
# End of commands

```

## Deferred troubleshooting

```sh
saved_mask=$aar_report_ret saved_detail=$aar_detail
decode_right_status "$saved_mask" --detail "$saved_detail" || :
explanation_fault=$drs_detail
# End of commands

```

# 6. Safe techniques

**Never repeat a completed action merely because its report failed.**

**Never pass an action status or `aar_ret` to `decode_right_status` as if it
were a report mask.** Status 32 from a command is an ordinary failure; mask 32
means positioning failed.

- Capture a status at once: `rc=0; command || rc=$?`.
- Under `set -e`, guard any call whose nonzero return you expect.
- An action function runs in a conditional context, so `set -e` does not act
  inside it. Check important commands there and return their failures.
- Save published results before the next call, logging helper or cleanup.
- Pair `aar_report_ret` with `aar_detail`, `hr_ret` with `hr_detail`, and
  `rs_ret` with `rs_detail`.
- Verify logging prerequisites before a critical operation. A failed
  announcement does not stop the action.
- Actions that call `exit` or `exec`, or hit a fatal shell error, bypass
  reporting.

## Subshells and background jobs

A subshell, pipeline or background job cannot publish variables back to its
parent. For quiet jobs, run the actions in the background and report from the
parent:

```sh
test -r "$first" & pid=$!
rc=0; wait "$pid" || rc=$?
j_msg "-$notice" -n -- "Read access to $first" || :
handle_result "$rc" || :
# End of commands

```

# 7. Compatibility and limitations

- The candidate was qualified on eight native shell invocations: sh, Bash
  POSIX mode, BusyBox ash, dash, ksh, mksh, yash and zsh in sh emulation.
- **The shell must support `set -o pipefail`.** Older dash releases do not;
  under dash 0.5.12 the shell prints "Illegal option" and the message is lost,
  both on screen and in the log.
- AAR is synchronous and assumes actions and dependencies return normally.
- A successful write does not prove that a terminal displayed a glyph.
- `j_msg` does not aggregate every failure across multiple `emit` calls.
- Some Unicode width functions elsewhere in the header have known issues on
  ksh, mksh, yash and zsh. See the package issue tracker.
