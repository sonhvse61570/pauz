# Pauz — Focus & Resume

> Pause the chaos. Resume with clarity.
> An app that helps you "package" your work context in 30 seconds when interrupted, and resume in under 5 seconds.

## Overview
- **One-liner**: Pause & resume deep work — save your context when interrupted and instantly regain your workflow.
- **Target user**: Deep knowledge workers (developers, designers, writers, researchers).
- **Core value**: Reduce cognitive load when resuming work, and make true deep work time visible.
- **Platform**: iOS first, Android to follow.

## Tech Stack
- **Framework**: Flutter
- **Backend & Auth**: Supabase (Postgres + RLS + Auth + Edge Functions) + Google/Apple OAuth
- **State Management**: Riverpod
- **Local Database**: Drift (SQLite) + Hive (for settings/cache)
- **Networking**: `supabase_flutter` + `dio`
- **Routing**: `go_router`
- **Native Integration**: `home_widget`
- **Notifications**: `flutter_local_notifications`
- **Architecture**: Local-first, background sync
- **Multilingual**: `intl` (6 languages)
- **Environments**: 3 flavors (dev, qc, prod)

## Getting Started

1. Set up your Flutter environment (using FVM is recommended).
2. Run `flutter pub get` to install dependencies.
3. Run code generation for Drift and other packages:
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```
4. Run the app: `flutter run`

## Documentation
For more detailed information about the product decisions, user flow, data model, and development roadmap, please check the [docs/core](docs/core) directory.
