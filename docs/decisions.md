# Decisions

Newest first. Add an entry when a choice would otherwise be questioned again.

| Date | Decision | Why |
|---|---|---|
| 2026-12-31 | Supabase is the backend for sign-in, syncing and sharing. Nothing is built on it yet, so lists stay on the device until #28 | The maintainer chose it over CloudKit, Firebase and our own service after reading [the comparison](backend-options.md). It leaves Android and the web possible, and agents can test the server side |
| 2026-12-31 | Movies come from TMDB, called directly from the app, so what people type in movie search leaves the device and goes to TMDB. Lists and rankings stay on the device | The maintainer chose TMDB, and calling it directly needs no backend |
| 2026-12-31 | The TMDB token is built into the app from `Config/Secrets.xcconfig`, which is never committed | Keeps it out of a public repo. Someone with a copy of the app could still extract it, which calling TMDB directly makes unavoidable |
| 2026-12-30 | The drag test runs by itself and reports as `drag`, which doesn't block a merge | CI's simulators miss the drag at random with either gesture (#10), while the maintainer found both work on a real iPhone. Unit tests still cover the order |
| 2026-12-29 | Each visible change gets its own UI test, recorded as an animated GIF with a full-size video beside the screenshots | The maintainer reviews by watching; GitHub plays GIFs inside comments but not linked videos |
| 2026-12-29 | `unit` runs on every push without a simulator; the `ui` walkthrough runs on request, after code review | Simulators are slow and unreliable on free Macs: checks took 27 to 54 minutes, against 3 for the fast check |
| 2026-12-28 | CI runs on Intel Macs (`macos-26-intel`) | GitHub is short of Apple silicon Macs and cancelled our jobs after 15 minutes without a machine; Intel ones started in 5 seconds |
| 2026-12-28 | Agents run in the cloud; GitHub's Mac runners build and test | Cloud agents run on Linux, and the owner's laptop sleeps at night |
| 2026-12-28 | GitHub Issues is the only backlog | One source of truth beside the code, with nothing to sync |
| 2026-12-28 | Public repo | Free Mac build minutes |
| 2026-12-28 | On-device data only | Lets agents build and test the core ranking experience before a backend exists |
| 2026-12-28 | iOS 26 minimum, no third-party packages | Current system APIs and little upkeep |
| 2026-12-28 | A person merges every PR | Trust first; revisit auto-merge for low-risk changes later |
