# Accounts and backend: options

**Decided: Supabase.** The maintainer chose it on December 31, 2026, after reading this comparison. Build
sign-in, syncing and sharing on it. The rest of this page is the comparison as it was written, which
recommended CloudKit, kept to show what was weighed. Prices and limits were checked on the same day, in
US dollars.

## What we need

- Your own lists on all your devices, still working offline ([#28](https://github.com/Chris-Madrona/Chris-test-project/issues/28))
- A friend you choose can view a list but not change it, and you can stop sharing ([#29](https://github.com/Chris-Madrona/Chris-test-project/issues/29))
- Two rankings side by side ([#30](https://github.com/Chris-Madrona/Chris-test-project/issues/30)), which any option can do once sharing works

**True of every option:**

- Putting the app on the App Store needs Apple's developer membership, [$99 a year][apple-fee].
- Agents have no Mac or iPhone. They can test the app against a stand-in for the backend, but a
  person should try real sign-in and sharing on devices.
- Sharing lists may bring in Apple's [rules on user content][review] (1.2), such as reporting and blocking.

## At a glance

| | CloudKit | Supabase | Firebase | Our own service |
|---|---|---|---|---|
| What it is | Apple's iCloud storage for apps | Hosted database with sign-in | Google's app backend | Small server we write, on Cloudflare |
| Cost to start | $0 beyond membership | $0, or $25 a month to avoid pausing | $0 | $0 |
| Sign-in | None to build: uses the phone's iCloud account | Apple, email, others | Apple, email, others | We build it |
| Android or web later | Hard | Yes | Yes | Yes |
| New third-party code in the app | None | Optional | Yes, in practice | None |
| Agents can test the server side | No | Yes | Yes | Yes |
| Leaving | Hard | Easiest | Medium | Easy |

## 1. CloudKit

- **Cost now and later:** Included in membership, with [up to 1 PB of storage per app][apple-fee]. Private
  lists [use each person's own iCloud storage][private-db], so growth costs us little. Apple
  [can introduce fees][apple-terms].
- **Privacy and location:** Lists sit in each person's iCloud account, and [we can't see them][private-db].
  We found no way to choose the country.
- **Sign-in:** Nobody signs in to our app, but [everyone needs an iCloud account][ck-database], friends
  included. A share holds [up to 100 people][ckshare].
- **Building:** SwiftData, which already stores our lists, can [sync them automatically][swiftdata-sync].
  First we'd adapt our data model (that sync requires optional relationships) and stop each new device
  adding its own starter categories. Sharing is separate work: [Apple's engineers suggest][forum] using
  CloudKit directly for simple shared data.
- **Testing:** The weak spot. Each simulator needs [an iCloud sign-in][ck-enable], and Apple's sharing
  walkthrough uses [two devices with two accounts][ck-sharing]. Our automated checks have neither.
- **Leaving:** Each person's app would have to copy their lists out, because we can't export them all.
  Released data fields [can't be deleted][ck-schema]. If membership lapses, people who have the app
  [keep access to their private data][apple-terms].

## 2. Supabase

- **Cost now:** [Free][sb-plans] for 50,000 monthly users and a 500 MB database, but with no automatic backups,
  and projects [pause after about a week of low use][sb-pause]. Pro is $25 a month: no pausing, daily backups.
- **Cost later:** [Pro includes][sb-billing] 100,000 monthly users and 8 GB, then $0.00325 a user and
  $0.125 a GB.
- **Privacy and location:** We [choose the region][sb-region], and can't change it later. We could read
  everyone's lists, so we'd be responsible for protecting them, for access rules and for a privacy policy.
- **Sign-in:** [Sign in with Apple][sb-apple] works inside the app, as do email and others. Apple requires
  [in-app account deletion][review] (5.1.1).
- **Building and testing:** Agents can run [the whole backend on Linux][sb-local] and test who can see
  what. We'd write the offline sync ourselves. Its Swift package needs your approval; plain web requests
  would avoid it, with more code.
- **Leaving:** Good. It's a standard Postgres database we can [export in full][sb-export], and it can be
  [self-hosted][sb-selfhost].

## 3. Firebase

- **Cost now:** The database is [free up to][fs-price] 50,000 reads and 20,000 writes a day and 1 GiB.
  Sign-in is free for [50,000 monthly users][gcip-price]. Without a billing account the limit may be
  3,000 a day (*unconfirmed*).
- **Cost later:** Pay as you go, from [$0.03 per 100,000 reads and $0.09 per 100,000 writes][fs-price]
  in the location that page shows first; others differ. Extra sign-in users start at
  [$0.0055 each][gcip-price].
- **Privacy and location:** We choose where lists are kept, permanently (*unconfirmed*). Sign-in data is
  processed only in the US (*unconfirmed*). As with Supabase, we'd hold everyone's data.
- **Sign-in:** Apple, Google, email and others, with the same account deletion rule.
- **Building and testing:** Google provides [a local copy for testing][fb-emulator] (*unconfirmed*). Its
  [iOS package][fb-sdk] would need your approval, and overlaps with the storage we already have.
- **Leaving:** Harder than Supabase. Exports need a billing account and use Google's own format
  (*unconfirmed*).

## 4. Our own service on Cloudflare

- **Cost now:** [Free][cf-workers] for 100,000 requests a day, with [5 GB of data][cf-d1].
- **Cost later:** From [$5 a month][cf-workers], including 10 million requests, then $0.30 per million.
- **Privacy and location:** We can [keep data in a region such as the EU][cf-location]. We'd hold
  everyone's data.
- **Sign-in:** Sign in with Apple, but we'd write the account handling and deletion ourselves.
- **Building and testing:** Agents can [run it all on Linux][cf-local]. It's also the most code to write
  and look after, including offline sync.
- **Leaving:** Good. The data [exports as standard SQL][cf-export] and the code is ours.

## The original recommendation

The maintainer chose Supabase instead.

**Choose CloudKit.** It fits this app best: no server to run, no passwords or other people's data to
protect, no new packages, and almost no cost as use grows.

The price is that agents can't prove syncing and sharing work, so you'd test those on real devices. To
limit the risk, #28 could start with a small trial that syncs one list between two of your devices.

**Choose Supabase instead** if you expect Android, a website or a combined community ranking within a
year or so. Moving everyone off
CloudKit later would be slow.

## Questions asked before the choice

The choice of Supabase settles 1 and 3. Sign in with Apple and the App Store still need the membership in 2.
Other open points are under
"Not decided yet" in [product.md](product.md).

1. **Is Apple-only fine for the next year or so?** You and every friend would need an Apple device
   and an iCloud account. Recommended: yes. If no, choose Supabase.
2. **Do you have a paid Apple developer membership, or will you buy one ($99 a year)?** CloudKit
   [can't be used without it][capabilities], so #28 can't start until it's active.
3. **Will you test syncing and sharing by hand?** It takes two devices and a second iCloud account, such
   as a friend's, for each change to those features. If no, choose Supabase, where agents can test more.

## How the figures were checked

- **Apple and Google Cloud:** read on the linked pages.
- **Supabase and Cloudflare:** their websites were blocked from where this was written. Figures come from
  the published source of those pages, in each company's own GitHub repository, linked here. Check the live
  [Supabase][sb-live] and [Cloudflare][cf-live] prices before paying.
- **Unconfirmed:** items marked that way come from search results for Firebase's pages, which
  were also blocked: [sign-in limits][fb-limits], [database location][fb-location],
  [privacy][fb-privacy], [local testing][fb-emulator] and [exports][fb-export].

[apple-fee]: https://developer.apple.com/programs/whats-included/
[apple-terms]: https://developer.apple.com/support/terms/apple-developer-program-license-agreement/
[capabilities]: https://developer.apple.com/help/account/reference/supported-capabilities-ios
[review]: https://developer.apple.com/app-store/review/guidelines/
[private-db]: https://developer.apple.com/documentation/cloudkit/ckcontainer/privateclouddatabase
[ck-database]: https://developer.apple.com/documentation/cloudkit/ckdatabase
[ckshare]: https://developer.apple.com/documentation/cloudkit/ckshare
[ck-enable]: https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app
[ck-sharing]: https://developer.apple.com/documentation/cloudkit/sharing-cloudkit-data-with-other-icloud-users
[ck-schema]: https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema
[swiftdata-sync]: https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices
[forum]: https://developer.apple.com/forums/thread/825496
[sb-live]: https://supabase.com/pricing
[sb-plans]: https://github.com/supabase/supabase/blob/master/packages/shared-data/plans.ts
[sb-billing]: https://github.com/supabase/supabase/blob/master/apps/docs/content/guides/platform/billing-on-supabase.mdx
[sb-pause]: https://github.com/supabase/supabase/blob/master/apps/docs/content/guides/platform/free-project-pausing.mdx
[sb-region]: https://github.com/supabase/supabase/blob/master/apps/docs/content/guides/platform/regions.mdx
[sb-apple]: https://github.com/supabase/supabase/blob/master/apps/docs/content/guides/auth/social-sign-in/auth-apple.mdx
[sb-local]: https://github.com/supabase/supabase/blob/master/apps/docs/content/guides/local-development/cli/getting-started.mdx
[sb-export]: https://github.com/supabase/supabase/blob/master/apps/docs/content/guides/platform/migrating-within-supabase/backup-restore.mdx
[sb-selfhost]: https://github.com/supabase/supabase/blob/master/apps/docs/content/guides/self-hosting.mdx
[fs-price]: https://cloud.google.com/firestore/pricing
[gcip-price]: https://cloud.google.com/identity-platform/pricing
[fb-sdk]: https://github.com/firebase/firebase-ios-sdk
[fb-limits]: https://firebase.google.com/docs/auth/limits
[fb-location]: https://firebase.google.com/docs/firestore/locations
[fb-privacy]: https://firebase.google.com/support/privacy
[fb-emulator]: https://firebase.google.com/docs/emulator-suite
[fb-export]: https://firebase.google.com/docs/firestore/manage-data/export-import
[cf-live]: https://developers.cloudflare.com/workers/platform/pricing/
[cf-workers]: https://github.com/cloudflare/cloudflare-docs/blob/production/src/content/docs/workers/platform/pricing.mdx
[cf-d1]: https://github.com/cloudflare/cloudflare-docs/blob/production/src/content/partials/workers/d1-pricing.mdx
[cf-location]: https://github.com/cloudflare/cloudflare-docs/blob/production/src/content/docs/d1/configuration/data-location.mdx
[cf-local]: https://github.com/cloudflare/cloudflare-docs/blob/production/src/content/docs/d1/best-practices/local-development.mdx
[cf-export]: https://github.com/cloudflare/cloudflare-docs/blob/production/src/content/docs/d1/best-practices/import-export-data.mdx
