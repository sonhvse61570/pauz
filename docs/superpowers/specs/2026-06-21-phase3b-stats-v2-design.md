# Phase 3B — Stats v2 Design

**Date:** 2026-06-21
**Status:** Approved
**Scope:** A dedicated Stats screen (replacing the `/stats` placeholder) with a period selector and a tag-distribution chart. Second slice of Phase 3 (Week 3). Independent of 3A reminders, 3C links/projects, 3D widget.

## Goal

Turn the `/stats` placeholder into a real analytics screen: pick a time period (Today / This week / All), and see total focus time, interrupt count, average interrupt duration, and a bar chart of snapshot counts per tag.

## Current state

- `/stats` renders `_ComingSoonScreen` (lib/app/router.dart).
- The home screen already shows today's focus time + interrupt count via `TodayStats.compute` (lib/features/stats/today_stats.dart) and `StatCard` (lib/shared/widgets/stat_card.dart).
- `TodayStats.compute` derives: focus time = sum of gaps between consecutive snapshots within the day; interrupt count = number of snapshots; avg interrupt = mean of `resumedAt - createdAt` over resumed snapshots.
- `allSnapshotsProvider` (StreamProvider<List<Snapshot>>) and `decodeTags(String)` already exist.

## Decisions

- **Period:** selectable `Today` / `Week` (last 7 calendar days incl. today) / `All` via a segmented control.
- **Tag distribution metric:** count of snapshots per tag (a snapshot with N tags contributes 1 to each). Focus-time-per-tag is intentionally not used — intra-day gaps cannot be cleanly attributed to a single tag.
- **Chart:** horizontal bar chart via `fl_chart`, tags ranked by count (descending).
- **Focus time over multi-day periods:** computed per calendar day (sum of intra-day gaps), then summed across days — a gap spanning a day boundary is never counted as focus.

## Architecture

Pure compute + widget, matching the repo's existing split (e.g. `TodayStats` + screen).

| File | Action | Responsibility |
|------|--------|----------------|
| `lib/features/stats/period_stats.dart` | create | **Pure.** `enum StatsPeriod { today, week, all }`; `List<Snapshot> filterByPeriod(List<Snapshot>, StatsPeriod, DateTime now)`; `PeriodStats.compute(List<Snapshot>)` → `Duration focusTime`, `int interruptCount`, `Duration avgInterrupt`, `Map<String,int> tagCounts`. Focus time groups by calendar day then sums intra-day gaps. No I/O. |
| `lib/features/stats/today_stats.dart` | modify | Refactor `TodayStats.compute` to delegate focus/interrupt/avg to `PeriodStats.compute`, keeping its current public API so the home screen is unchanged. Single source of truth for focus-time math (DRY). |
| `lib/features/stats/stats_screen.dart` | create | `StatsScreen`: a `SegmentedButton<StatsPeriod>`, three `StatCard`s (focus time, interrupts, avg interrupt), the fl_chart tag bar chart, and an empty state when the filtered list is empty. |
| `lib/features/stats/tag_bar_chart.dart` | create | Small widget wrapping fl_chart's `BarChart` for a `Map<String,int>` (ranked, labeled). Isolated so the screen stays focused and the chart is swappable. |
| `lib/providers/providers.dart` | modify | `statsPeriodProvider` (`NotifierProvider<StatsPeriodNotifier, StatsPeriod>`, default `today`); `statsProvider` (`Provider<PeriodStats>` computing from `allSnapshotsProvider`'s current value + the selected period; returns empty stats while the stream is loading). |
| `lib/app/router.dart` | modify | `/stats` → `const StatsScreen()` instead of `_ComingSoonScreen`. |
| `lib/l10n/app_en.arb`, `app_vi.arb` | modify | Strings: `statsPeriodToday`, `statsPeriodWeek`, `statsPeriodAll`, `statsFocusTime`, `statsInterrupts`, `statsAvgInterrupt`, `statsByTag`, `statsEmpty` (en + vi). |
| `pubspec.yaml` | modify | Add `fl_chart`. |

## Data flow

`allSnapshotsProvider` (stream of all snapshots) → `statsProvider` reads the current list + `statsPeriodProvider` → `filterByPeriod` → `PeriodStats.compute` → screen renders cards + chart. Selecting a period updates `statsPeriodProvider`, recomputing reactively.

## Period semantics (`filterByPeriod`, using `createdAt`)

- `today`: snapshots whose `createdAt` falls on the same calendar day as `now`.
- `week`: `createdAt` within the last 7 calendar days (today and the 6 prior days), local time.
- `all`: every snapshot.

## Empty state

When the filtered list is empty, show `statsEmpty` instead of zeroed cards + an empty chart. The three cards may still render zeros for non-empty-but-no-resume cases; the empty state is only for zero snapshots in the period.

## Testing

- `PeriodStats` unit tests: `filterByPeriod` for each period (boundary days), focus time with per-day grouping (a two-day list must not count the cross-midnight gap), `tagCounts` (multi-tag snapshots, untagged snapshots excluded), `avgInterrupt` over resumed-only, and the empty-list case.
- `TodayStats` delegation: existing today-stats tests must still pass unchanged.
- `StatsScreen` widget test: renders the three cards and the chart for seeded data; switching the `SegmentedButton` changes the displayed numbers; the empty state shows when there are no snapshots. fl_chart is rendered (not golden-tested) — assert the `TagBarChart`/`BarChart` widget is present, not pixels.

## Out of scope

- Per-tag focus time; date-range custom picker; trends over time / line charts; export.
- 3C links/projects, 3D widget.
