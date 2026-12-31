# Architecture

| Folder | Contents |
|---|---|
| `RankerApp/App` | Entry point and data store setup |
| `RankerApp/Catalog` | Finding real movies: `CatalogSource`, its TMDB version and a sample version |
| `RankerApp/Models` | SwiftData models and their rules |
| `RankerApp/Features/<Name>` | Screens, grouped by feature |
| `RankerApp/Shared` | Small helpers used by several features |
| `Config` | Build settings, and the `Info.plist` that passes the TMDB token to the app |

## Data

`RankCategory` has many `RankList`s, one of them main. A `RankList` has many `RankItem`s.

- `RankCategory` creates its main list, which can't be removed.
- `RankList` keeps item positions contiguous from zero. Read items through `rankedItems`, because
  SwiftData doesn't preserve relationship order.
- Every model has a stable `id`, so a backend can be added later.
- Once people have the app installed, a model change needs a SwiftData migration plan. Call out any
  model change in the PR's risks section.

## Patterns

- Views read models directly and call model methods. Add an `@Observable` type only when a screen
  has real logic of its own.
- The app target is main-actor by default. SwiftData models stay nonisolated, so helpers they use
  must be marked `nonisolated`.
- Navigation uses values: `NavigationLink(value:)` with destinations declared in `CategoriesView`.

## Tests

- Unit tests use Swift Testing and an in-memory store. `Package.swift` runs them on macOS without a
  simulator, leaving out files that import SwiftUI. Keep logic that needs unit tests in files that
  don't import it, and make sure those files also compile for macOS.
- The UI test uses its own on-disk store (`--ui-testing`, plus `--reset-store` to clear it), so it can
  check that data survives a relaunch. Screenshots named like `01-categories` appear on the PR.
- Xcode records every UI test, and `scripts/export-media.py` turns each recording into a short clip with
  the waits cut out. Clips of the UI tests a PR adds or changes go at the top of its media comment, so
  each feature gets its own file in `RankerAppUITests`, with a class of the same name.
- CI uses the default Xcode on GitHub's `macos-26-intel` runner, currently Xcode 26.6 and iOS 26.5.
  Code must build there and in Xcode 27. These machines are slow, so UI tests need generous waits.
