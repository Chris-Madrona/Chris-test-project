# Decisions

Newest first. Add an entry when a choice would otherwise be questioned again.

| Date | Decision | Why |
|---|---|---|
| 2026-12-28 | CI runs on `macos-latest`, not `xcode-27` | GitHub cancelled `xcode-27` jobs that waited 15 minutes without a machine; `macos-latest` started in 35 seconds |
| 2026-12-28 | Agents run in the cloud; GitHub's Mac runners build and test | Cloud agents run on Linux, and the owner's laptop sleeps at night |
| 2026-12-28 | GitHub Issues is the only backlog | One source of truth beside the code, with nothing to sync |
| 2026-12-28 | Public repo | Free Mac build minutes |
| 2026-12-28 | On-device data only | Lets agents build and test the core ranking experience before a backend exists |
| 2026-12-28 | iOS 26 minimum, no third-party packages | Current system APIs and little upkeep |
| 2026-12-28 | A person merges every PR | Trust first; revisit auto-merge for low-risk changes later |
