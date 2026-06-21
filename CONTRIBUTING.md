# Contributing

This project follows the **Gitflow** branching model. Read this before opening a pull request.

## Branch model

| Branch | Role | Branches from | Merges into |
|--------|------|---------------|-------------|
| `main` | Production. Every commit is a released, tagged version. | — | — |
| `develop` | Integration branch (the **default branch**). Always deployable-ish. | — | — |
| `feature/*` | New features and enhancements. | `develop` | `develop` |
| `bugfix/*` | Non-urgent fixes for work already on `develop`. | `develop` | `develop` |
| `release/*` | Stabilise + version-bump for an upcoming release. | `develop` | `main` **and** `develop` |
| `hotfix/*` | Urgent fix for a bug in production. | `main` | `main` **and** `develop` |

Branch names use a type prefix and a short kebab-case description, e.g.
`feature/lockscreen-widget`, `bugfix/sync-watermark-off-by-one`,
`release/1.1.0`, `hotfix/1.0.1-crash-on-launch`.

## Day-to-day flow (features & bugfixes)

```bash
git checkout develop
git pull
git checkout -b feature/my-thing
# ... commit work ...
git push -u origin feature/my-thing
gh pr create --base develop        # PR targets develop (the default base)
```

CI (format + analyze + test) must pass before the PR can merge. Open PRs against
`develop`, never directly against `main`.

## Cutting a release

Releases flow `develop → release/* → main`, then a tag triggers the build.

```bash
git checkout develop && git pull
git checkout -b release/1.1.0
# bump `version:` in pubspec.yaml to 1.1.0+<build>, update changelog/docs
git commit -am "chore: bump version to 1.1.0"
git push -u origin release/1.1.0
gh pr create --base main           # release PR targets main
```

After the release PR is merged into `main`:

```bash
git checkout main && git pull
git tag v1.1.0 && git push origin v1.1.0   # triggers .github/workflows/release.yml
```

The release workflow builds the production Android APK + AAB and publishes a
GitHub Release with an auto-generated changelog. Finally, **back-merge `main`
into `develop`** so the version bump and any release fixes are not lost:

```bash
git checkout develop && git pull
git merge --no-ff main && git push
```

## Hotfixes

Same as a release but branched from `main`:

```bash
git checkout main && git pull
git checkout -b hotfix/1.0.1-fix-crash
# fix + bump patch version
gh pr create --base main
# after merge: tag v1.0.1, then back-merge main into develop
```

## Conventions

- **Commits:** Conventional Commits — `feat:`, `fix:`, `ci:`, `build:`, `chore:`,
  `docs:`, `style:`, `refactor:`, `test:`.
- **Versioning:** semver tags `vMAJOR.MINOR.PATCH`. The version name comes from
  the tag; the build number is the CI run number.
- **Before pushing:** `dart format .`, `flutter analyze`, `flutter test` should
  all be clean — CI enforces the same gate.

## Protected branches

`main` and `develop` require a pull request and a green CI run before merging;
direct pushes are blocked. Cut branches off `develop` (or `main` for hotfixes)
and merge through PRs.
