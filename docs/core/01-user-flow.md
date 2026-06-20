# 01 — User Flow

## Navigation Map

```
Launch
  │
  ├─ First time ──► Onboarding (3 screens) ──► Permission (notif) ──► Home
  │
  └─ Returning ───► Home
                      │
   ┌──────────────────┼─────────────────────┬──────────────┐
   ▼                  ▼                      ▼              ▼
Create Snapshot   Timeline             Stats          Settings
   │                  │                                    │
   ▼                  ▼                                    ▼
Confirm           Snapshot Detail                    Paywall (Pro)
   │                  │
   ▼                  ▼
(Widget hint)      Resume ──► Start working ──► Home
```

## Screen Details

### Onboarding (first time only)
- Screen 1: "You lose 23 minutes every time you are interrupted" — state the problem
- Screen 2: "Package your context in 30 seconds" — snapshot demo
- Screen 3: "Resume right from the lock screen" — widget demo
- End: request notification permission (optional, can skip)

### Home
- Today's stats: focus time, interrupt count
- Main CTA "Snapshot now" (primary color, most prominent)
- Recent snapshot list (tap to resume)
- Bottom nav: Home / Timeline / Stats / Settings

### Create Snapshot (core flow)
- 3 text fields: `task`, `progress`, `next_step`
- 30s countdown timer (signal, not a hard limit)
- Quick select tag chips
- Only the 1st field is required to save
- Nice-to-have: paste attached link

### Confirm
- Recap the 3 entered fields
- Gentle prompt about the lock screen widget
- Go to home or view widget

### Timeline
- List snapshots by day, group by date
- Filter by tag / project
- Each item: task, time, status (active / resumed)
- Tap → Snapshot Detail

### Snapshot Detail / Resume
- Show all 3 fields + elapsed time
- "Next step" in bold — the first sentence to start again
- "Start working" button (marks `resumed_at`)
- Attached link (if any) is clickable

### Stats
- Focus time by day/week
- Average interruptions
- Time distribution by tag/project
- AI summary at end of day (Pro)

### Settings
- Account, sync status
- Reminder settings
- Manage tags/projects
- Upgrade to Pro

### Paywall
- Free: 10 snapshots/month, no sync, no widget
- Pro $4.99/month: unlimited, sync, widget, AI summary
