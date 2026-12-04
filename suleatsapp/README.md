# suleatsapp

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Review lifecycle

`active_reviews/{slotId}` contains only `userId` and `postId`. The slot key is
`review:{uid}:meal:{foodId}` or `review:{uid}:eatery:{carinderiaId}`. New reviews
use independent `community_posts/review-instance:{autoId}` documents with an
immutable `reviewSlotId`. The app creates both documents in one transaction.
Deleting a review clears its contents and records `deletedAt` on the original
post while releasing its active slot in the same transaction.

Comments, Helpful votes, and report target paths belong to the post instance.
A new review begins with a server timestamp and no previous interactions. The
old tombstone and its report references remain at their original paths.

Canonical reviews from Phase 4 already use the slot key as their post ID. They
continue to block duplicates while active and can be edited or deleted in
place. They need no backfill or ID changes. Unowned legacy posts remain unowned.
Before a production rollout, audit any manually imported typed reviews with
noncanonical IDs or conflicting ownership. Resolve those records using trusted
data. Coordinate the revised client with the reviewed rules, since older
clients still try to create reviews at canonical post IDs and cannot submit
under the new rules. The emulator runs the reconciled candidate at
`firestore.production.rules`.

The development preview runs with
`flutter run --debug -t lib/dev/community_preview.dart`. Reviews and interactions
in this preview stay in memory and reset on relaunch.

## Price verification and ratings

Profile links to **My price updates**. The **Price verification** queue
requires a refreshed Firebase ID token with the trusted custom claim
`admin: true`. An authorized Firebase administrator can provision that claim
through the Admin SDK. The app does not assign it from profile data.

- `price_updates/{id}` retains `foodId`, optional `carinderiaId`,
  `submittedBy`, `basePrice`, `proposedPrice`, `status`, and `createdAt`.
  New submissions can include catalog-validated `foodName` and
  `carinderiaName` snapshots. Decisions add `reviewedBy`, `reviewedAt`,
  optional `reviewNotes`, and either `verificationMethod` and `publicPostId`
  for approval or `rejectionReason` for rejection. The submitter and admins
  can read this entire private record, including notes.
- Approval atomically updates `foods.price` and
  `foods.lastPriceUpdateId`, closes the proposal, creates the admin-only
  `price_publication_links/{publicPostId}` receipt, and publishes one
  sanitized `community_posts/{publicPostId}` with type
  `verified_price_update`. The public ID is independent of the private
  proposal ID. Rejection only closes the proposal. A stale proposal should
  be rejected or reassessed through a fresh submission.
- Ratings come from active typed review documents. Meal reviews contribute
  only to the meal rating. Establishment-level reviews contribute only to
  the establishment rating. Ratings are calculated from an authenticated
  listener. There are no stored aggregates to backfill, and guest screens
  prompt users to sign in to see ratings.

The price queues and ratings listener use single-field equality queries.
No new composite indexes are required. Existing proposals remain readable
without the optional fields. An approval requires a valid current food
and an eatery resolvable by document ID or an unambiguous matching legacy
catalog name. Existing legacy Community price posts stay unverified.
Review `firestore.production.rules` before any future
rollout. Client-side official catalog price changes now require the approval
transaction. Trusted administrative maintenance using the Admin SDK is
outside the client rules.

In the local Community preview, choose **Create a post → Update a price**
to open the simulated history and administrator queue. Approval, rejection,
publication, and review-driven rating changes stay in memory.

## Threaded comments

Threads use the existing flat `community_posts/{postId}/comments/{commentId}`
subcollection. Top-level comments have neither relationship field. Replies
store `parentCommentId` pointing to the original top-level comment. A reply
addressed to another reply also stores its `replyToCommentId`. All replies
display at the same indentation. Existing comments need no migration or
new composite index.

The sheet counts active comments and replies from the same live snapshot.
It does not store a writable aggregate on the post. Deletion clears the
body and sets `deletedAt`, retaining IDs for existing replies and private
reports. A deleted root appears as a placeholder while it has active
replies. That thread remains readable, and its existing replies retain
their edit, delete, and report controls. It is closed to new replies.

Local Firestore rules validate both references within the post, require
active targets, and reject relationship or ownership changes. Deploying
the rules requires a separate rollout. The local Community preview has
populated, empty, and deleted-parent threads to test without Firebase.

## Production rules candidate

`firestore.production.rules` is the complete candidate for the
`suleats-64d38` default database. `firebase.emulator.json` uses that exact
file for local verification. The default Firebase CLI configuration
does not reference it. Run from this directory:

```bash
firebase emulators:exec --project demo-suleats --config firebase.emulator.json --only auth,firestore "node --test test/emulator/firestore.test.mjs"
```

### Compatibility and security

- Guests can read `foods` and `carinderias`. Treat every field in those
  collections as public. The unauthenticated audit on 2026-12-04 found
  20 food and 19 eatery documents, all using fields present in the public
  Flutter catalog models. The audit compared field names and omitted record
  values and identifiers from its output.
- Profile reads and creates belong to the authenticated owner. Creation
  supports the signup fields `name`, `email`, and `createdAt`, as well as
  preference merges when a profile document is missing. Updates may change
  only `name`, `photoURL`, `photoUpdatedAt`, `defaultArea`, `defaultBudget`,
  `noPorkDefault`, and `vegDefault`. Profile deletion is denied to clients.
- Review slots, threaded comments, votes, and private reports add the
  paths missing from the deployed rules described by the team. Existing
  unowned posts remain unowned. Only other users can vote on an owned post.
  If a historical self-vote exists, any cleanup must reconcile the
  counter and vote atomically through separately authorized maintenance.
- Private submissions stay visible to their submitter and trusted admins.
  A different trusted admin must approve or reject a proposal. Approval still
  requires the atomic official-price, private decision, receipt, and
  sanitized-feed writes. An older client without the revised workflow may
  require a coordinated release.
- Trusted admins can create foods with positive integer prices, edit
  non-price food metadata, and manage eatery records, including deleting
  an eatery after checking its references. Client food hard deletion and
  standalone price changes are denied. Audit any teammate tools that
  depend on these operations or that store extra profile fields before
  publishing. The existing IAM-authorized Firebase Console or server
  maintenance path can handle exceptional catalog cleanup after review.
- Trusted admins can read reports and publication receipts. Client rules
  grant no privileged moderation edit or deletion of another user's post,
  comment, or report. Use a separately authorized maintenance process if
  moderation requires changes. Client ownership and report reasons are
  validated without display-name matching.
- Debug review failures print an operation stage and an allowlisted error
  code. The diagnostic line omits exception messages, document paths,
  auth identifiers, and submission data.

### Console rollout and rollback

1. Have an authorized teammate open **Firestore Database → Rules** for
   `suleats-64d38` and confirm the `(default)` database. Save the exact
   deployed source, release identifier or timestamp, and relevant index
   definitions in the team's restricted backup location. Confirm a
   rollback owner and retention of any existing approved backups.
2. Compare the saved rules with the candidate. Confirm guest catalog data
   is public and reconcile any legitimate teammate workflow before
   proceeding. Run the emulator suite and the two-account checks below in
   a designated non-production environment first.
3. After explicit approval, publish the reviewed candidate in the Console.
   Retest public catalog reads, registration and profile edits, Community,
   and permitted admin operations with designated accounts.
4. If access regresses, restore the previous source from the backup or
   rules history, publish it, and verify the previous behavior. Rolling
   back rules does not undo writes made while the candidate was live.
   Preserve affected records for a separate review.

### Two-account smoke test

1. Signed out, confirm direct catalog reads work and Community, reports,
   and price proposals are inaccessible. The existing Flutter startup
   still shows Login when signed out.
2. With account A, create a profile and update a supported preference.
   Create one meal review and one eatery review, reject a duplicate,
   then delete and recreate a review. Confirm A cannot Helpful-vote on it.
3. With B, read A's review, toggle Helpful twice, leave a comment and a
   reply, and submit a report. Confirm B cannot edit A's content or profile,
   and A cannot read B's report or private proposal. Verify counts exclude
   tombstones, and that a denied comments read displays no number.
4. If B is already a trusted admin in staging, have B approve A's proposal.
   Check the accepted price and exactly one sanitized summary. Verify B
   cannot decide B's own proposal. Exercise authorized catalog operations
   using disposable staging records only.

## Session 2 catalog handover

Home, Meal Results, Meal Details, and Eatery Details share the same
catalog photography component. It reserves the image area before loading
and shows a neutral food icon when an image is unavailable. Android release builds
declare Internet access in the main manifest. Debug and profile manifests
already declared it.

A read-only check of the live catalog on 2026-12-04 found 20 menu items using
15 distinct Unsplash URLs. One shared URL returned HTTP 404 for Porksilog +
Free Extra Rice and Combo 2 (Bacon, Spam, Egg & Rice). Thumbnail requests
for the other 14 sources returned JPEGs with permissive CORS headers.
Device and browser rendering still need a manual check.

Replace these catalog associations with dish-specific photos through the
team's normal catalog review process:

- **Unavailable** — Porksilog + Free Extra Rice and Combo 2 (Bacon, Spam,
  Egg & Rice).
- **Visibly mismatched or ambiguous stock photos** — Beef Steak + Rice,
  Chowpoint Sulit Rice Meal, Hungarian Sausage + Rice, Chicken Poppers
  (12 pcs) + Rice, Beef Pares + Garlic Rice, Bicol Express + Rice, Pork Sisig
  + Rice + Free Soup, Banana Rhum-a (3 pcs), Ginisang Monggo + Rice,
  Tortang Talong + Rice, Chicken Adobo + Rice, Chicken Teriyaki Rice Bowl,
  Pinakbet + 1 Rice, Half-Menudo + 1 Rice, 2 pcs Pork BBQ + Java Rice,
  Chopsuey + Rice, and Lumpiang Shanghai (4 pcs) + Rice. Examples include
  fried rice for Tortang Talong, dumplings for banana rhum-a, and pizza
  for Bicol Express.
- The breaded chicken photo is retained for Breaded Chicken + Rice. It
  shows the breaded main dish, and its provenance as a photo of the
  establishment's serving is unverified.

The app displays the original catalog URLs for handover. Existing stock
photos are temporary representative imagery. Their availability does not
verify that they depict the named dish or an actual serving.

The live eatery documents have no address or directions URL. Eatery Details
shows the unavailable state until a reviewed HTTPS Google Maps Directions
or Apple Maps link with an explicit destination is provided. The app opens
that link externally.

The catalog has no structured meal category or included-rice field.
The menu groups items with explicit complete-meal names or identifiable
snack/side names. Ambiguous entries appear under Other menu items.
A rice inclusion note requires an explicit rice reference. Verified
price history reads only matching public summaries. Ordinary price
submissions start in Community → Create a post → Update a price.

For a manual check, run `flutter run --debug -t lib/dev/community_preview.dart`
and open a linked eatery. Check Menu, Reviews, Updates, and Back. In an
authorized app session, open a meal from Home → Find meals, continue to
its eatery, and go back twice. Confirm the selected budget, filters, and
scroll position, and check image behavior in the release build.

## Community handover

Community, Meal Details, and Eatery Details share the same engagement
footer. The comment count uses the existing comments snapshot and
includes active replies. Deleted comments and deleted-parent placeholders
are excluded. During loading, offline cache reads, or permission errors,
the footer shows the Comments action without a count. The existing
discussion sheet still shows its own loading and error states.

Helpful changes immediately on tap. The app blocks another tap while
the existing Firestore transaction updates the private vote and post
counter together. The committed count is shown while fresh listeners
reconcile the vote and total. A failed write restores the previously
displayed state and leaves the action available to retry. Authors see
the live count on their own posts.

Visible cards subscribe to comment threads using the existing comments
query because the post schema has no aggregate comment counter. This
adds Firestore reads when browsing the feed. Cards use a direct count
listener after a successful Helpful change so a delayed feed update
cannot replace the committed total.

### Manual checks before rollout

1. In staging with two authorized accounts, open the same review in
   Community and in Meal or Eatery Details. Verify that an eligible vote
   and its removal respond immediately, that the other account sees
   the server-confirmed count, and that the author cannot vote on it.
2. Confirm the footer counts a reply under a deleted parent and excludes
   the placeholder. Check the comment sheet on a narrow device with the
   keyboard open.
3. Check vote recovery on a slow connection and again after disconnecting.
   Confirm a failed write returns to the previous state and can be retried.
4. Review the [catalog photography audit](#session-2-catalog-handover) for
   the replacement-photo list and test original image URLs on the release
   device. The catalog photos remain temporary representative imagery.

For this refinement, hand over the shared post widgets, Community
interaction contract and service, preview interaction store, affected
Flutter tests, and this README. For a complete project handover, review
the existing working-tree changes with their authors, including the
app routes and screens, shared catalog widgets and models, auth reset
work, emulator configuration and rules candidate, and the dependency
lockfile and matching platform plugin registration. Keep build output,
local emulator logs, and private configuration out of the handover.
