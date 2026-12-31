# Crimson shell design

[Open the interactive prototype](crsh-prototype.html) · [Current crsh reference](crsh.md)

**Recommendation — A, Side panel.** Keep the command, its result and the next prompt in one column. Use the right side to answer two questions without interrupting the draft. What is running? What is consuming resources? Give the whole window back to the terminal with a single toggle.

This is a design proposal and build tracker. The HTML file works offline with sample data. It runs no programs and changes no processes. The existing `win`, `linux`, `linuxpath`, `winpath` commands, Phase 1 `|>` typed row pipelines (`ps --all|--windows|--linux`, `filter`, `sort-by`, `take`, `select`, `to-jsonl`), and the `F1` interactive command finder are implemented in `shell/`. Background job commands and the desktop Activity UI below remain proposed additions.

## Try a debugging session

1. In **A**, select **blood.exe** in the result. Compare its host, PID and command line with the build in **Job %3**.
2. Select **Stop**, then cancel. Try it again and confirm. The live list loses the process. The original result remains readable. Select its row again to see that it exited.
3. Select **Rerun**. Edit the inserted command or press Enter for a new job ID. The original logs remain available.
4. Press **F1**, type `git`, and compare the Windows and Arch results. Enter inserts the selected command. A second Enter runs the sample. Escape cancels the search.
5. Enter `ps --all |> filter rss_mb gt 200 |> sort-by rss_mb --desc`. Sort by CPU and select **View JSON**. Numeric fields stay numeric.
6. Use the bottom arrows to compare layouts with the same data. **Reset** returns to the original session.

| Layout | Best fit | Cost |
| --- | --- | --- |
| **A · Side panel** | Debug a command while watching jobs and machine load | Reduces line width. Collapse Activity before a narrow split. |
| **B · Inline** | Read lengthy build logs or large tables in separate command blocks | Opening Activity covers the right edge of the document. |
| **C · Monitor** | Keep several sessions and job output in sight | The lower dock takes roughly one third of the available height. |

The layout switcher, reset control, sample user `dev`, frozen charts and command fixtures belong to the prototype. The desktop app should use its own tab strip, window controls, Agent tab and split behavior. The prototype only models the shell workflow.

## Interaction contract

- **Session pills** share the same selected state in the horizontal tabs and the session list. Use a 31 px high graphite surface (`#202024`), 10 px corner radius, 1 px edge (`#303036`) and regular-weight white title. Align a 6 px blue dot inside a 14 px halo at the trailing edge. Keep inactive sessions flat with a muted age in the same position. Elide the title first. The dot means selected, independent of running jobs. Expose the selection to assistive technology.
- **Command search** lives in the active `crsh` editor. Keep Ctrl+K for deleting to the end of the line, Ctrl+R for history and Tab for completion. F1 opens discovery. Preserve the draft, cursor and selection on cancel. Rank exact and prefix matches ahead of fuzzy matches. Show the origin and the literal insertion text. Never launch a candidate while searching. A raw Linux tab owns its own readline keys. The demo provides a small sample menu there to illustrate the distinction.
- **Activity** opens from the panel button or Ctrl+Shift+J. Keep Ctrl+Shift+L for Linux. When the panel opens, retain the draft and avoid moving the visible scroll position. The Jobs badge counts running jobs. The Processes badge counts the last collected rows. Display status in words as well as color.
- **Geometry** uses the existing native tab strip above both panes. Start at 30% of client width, bounded to 355–480 logical pixels. Use an overlay if the remaining terminal would be narrower than 80 columns per pane. Hide on first use at widths up to 920 pixels. Escape dismisses the foremost overlay. Return keyboard focus to the previously active pane.
- **Visual hierarchy** uses Crimson red for the prompt, active tab and CPU trace, violet for memory and branch names, mint for running states, and blue for paths. Use the existing mono metrics for output and the UI face for chrome. Show the illustrated wordmark once on a fresh interactive tab. Omit it for scripts, redirected output, small panes and restored scrollback.
- **Keyboard and text access** keep the existing terminal usable without a pointer. Results print as plain aligned text in a PTY. The desktop can expose the same records in Activity. The prototype's clickable scrollback rows require a reliable way to associate output with a snapshot. Ship drawer selection first if the terminal cannot preserve those associations through reflow.

## Shell language

```sh
# Existing text pipeline
win git ls-files | linux grep '\.blood$' | wc -l

# Proposed typed rows and an explicit return to text
ps --all |> sort-by cpu --desc |> take 5
ps --windows |> filter rss_mb gt 200 |> select name pid rss_mb
ps --linux |> select host pid name |> to-jsonl

# Proposed background control
job start blood build --release
jobs
job logs %3
job stop %3
```

Keep plain `ps` and ordinary `|` compatible with today's output. A row source feeding `|>` produces a schema and typed records. Recognize the connector outside quotes and before matching `|` or `>`. Use `filter` because `where` already aliases `which`. Use `gt`, `lt` and `eq` so comparison operators stay distinct from redirection. Keep existing `&`, `&&` and `&>` behavior.

Validate fields and types before processing. Preserve input order for equal sort keys. Keep missing values last and display them as an em dash. Encode them as JSON null. A text consumer following a row stage requires `to-jsonl`. Report the stage number, unknown column and available fields on failure. Sorting headers changes only the displayed subset. Export uses the displayed column order. Keep row identity outside projected fields.

| Field | Semantics |
| --- | --- |
| `host` | Windows or the named WSL distribution |
| `name`, `pid` | Executable display name and host-local integer PID |
| `cpu` | Percent of that host's logical CPU capacity over two samples. Unavailable until the second sample. |
| `rss_mb` | Resident memory in decimal MB. Use the Windows working set or Linux RSS. |
| Private identity | Host, distribution, boot or session identity, PID and creation time. Never infer identity from the displayed PID alone. |

Use the physical Windows host for the overview chart. Adding WSL totals would double count guest usage. Label the scope and sample age. Keep the last good snapshot with a stale indicator when a collector fails. An unknown metric is different from zero.

## Runtime design in Blood

| Area | Where to start | Change |
| --- | --- | --- |
| Parser and evaluator | `shell/parser.blood`, `shell/eval.blood` · `lex_shell`, `parse_shell`, `Pipeline`, `eval_pipeline` | Represent text and row connectors separately. Keep command exit status and stderr separate from the payload. Format rows at a display or serialization boundary. |
| Command finder | `shell/readline.blood` · `complete_shell_token`, `shell_readline_interactive` and `ui/state.blood` · `tui.fuzzy_score` | Cache command names with origin, display label and insertion text. Merge built-ins, aliases, functions, PATH and local history. Invalidate on relevant changes. Never probe WSL on each keystroke. |
| Collectors | `shell/builtins_sys.blood` · `builtin_ps` and `shell/platform.blood` · `wsl_options` | Today's tasklist and ps output lack reliable CPU and creation times. Add a Windows collector and an optional Linux collector compiled from Blood. Reuse the selected distro and account. Return partial rows with explicit unknowns. |
| Jobs | `shell/repl.blood`, `shell/eval.blood` · `run_shell_cli`, `run_external_stage` | One supervisor per interactive shell owns each linear `std.sys.IoChild`. Keep handles outside cloneable `ShellState`. Snapshot cwd, argv and environment at launch. Initially support a single external program with closed stdin. Reject interactive commands and compound job expressions with a useful message. |
| Desktop | `desktop/state.blood`, `desktop/view.blood` · `DesktopState`, `draw_desktop`, `pane_viewport_dims`, `resize_all_tabs` | Share the same content rectangle for rendering, hit testing, split offsets and PTY sizes. Store UI data separately from linear handles. Use the existing Blood UI renderer. Keep the prototype HTML out of the runtime. |

### Ownership and failure handling

- Start with `std.sys.spawn_io`, a child group and captured streams. Drain stdout and stderr fairly on a worker, including while a foreground command runs. Keep a bounded tail per job and mark truncated logs. Poll completion and consume each handle exactly once. Repaint the prompt without overwriting an edit.
- Use `Starting → Running → Done / Failed` and `Running → Stopping → Stopped`. Recheck completion before sending a stop. If a process exited naturally during confirmation, report its real status. A failed stop stays visible. Rerun creates a new job. On tab close with active jobs, offer cancel or stop and close.
- Scope job IDs to the owning shell. Each desktop tab runs a separate process. Before sharing Activity across tabs, add an inherited private IPC channel for versioned events, job IDs and acknowledgments. Route requests to the originating session. Keep PTY text, titles and escape sequences outside this control channel. Agent durable tasks have a separate lifecycle.
- The first release can inspect unrelated processes but can only stop owned jobs. Confirm the program, host and PID. For Linux, use a guest-side owner capable of checking identity and managing the guest process group. Closing the Windows launcher alone cannot establish that a guest job stopped. Disable Stop if control is unavailable.
- Keep WSL idle by default. Enable guest collection only on explicit Linux use or an all-host request. Show the actual distribution and user, flag root, and never change the user's default account. Keep host collection and job launch out of sandboxed or read-only agent sessions. Omit unneeded command lines, credentials and environment data from logs.

## Build order and acceptance checks

1. **Prompt and records (implemented).** Test cancel with a partially edited Unicode line, duplicate Git candidates, quoted connectors, numeric ordering, missing fields, and unchanged text pipelines (`shell/rows_tests.blood`, `shell/finder_tests.blood`).
2. **Local jobs.** Test large simultaneous stdout and stderr, failed launch, immediate exit, cancellation during exit and closing a busy tab. No unbounded buffers or leaked child handles.
3. **Read-only Activity.** Exercise narrow splits, keyboard focus, stale rows, unavailable WSL and two hosts sharing the same PID. The shell must stay responsive with Activity closed.
4. **Cross-tab and guest control.** Test owner disconnects, distro changes, PID reuse and guest descendants. Enable Linux stop only when the guest owner can confirm the outcome.
