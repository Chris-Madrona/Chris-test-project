# Product

People rank their favorites in a category, such as books, movies, food or destinations.

- **Category:** a topic. Each has one main list.
- **Sublist:** a narrower list in a category, such as Baked Goods in Food or Non-fiction 2026 in
  Books. Anyone can create one, much like a subreddit.
- **Ranking:** an ordered set of items. Order is the point of the app, so reordering must feel great.

## In the app today

Starter categories, sublists, and lists you can add to, edit, delete from, reorder and share as text or
an image. In Movies, adding starts with a search for real movies from TMDB, and typing one in yourself
still works. Everything is saved on the device.

## Not decided yet

Agents must not settle these. Label related issues `needs-info`.

- Is a list one person's ranking, a community ranking combined from many people, or both?
- Is a sublist separate from the main list, or a filtered view of it? Today they're separate.
- Accounts: how people sign in, where their data is kept, and when to pay for the backend. The backend
  itself is decided: Supabase (see `docs/decisions.md`)
- Sharing and moderation
- Can people create categories, or only sublists?
