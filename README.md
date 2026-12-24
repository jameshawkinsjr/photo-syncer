# Photo Syncer

A Mac app that pushes photos from **Photos albums** or **folders** to the albums your
picture frames show: **Amazon Photos**, **Google Photos**, **Pix-Star**, and plain
**folders** (for a home dashboard or anything else that reads files). Sign in to as many
accounts as you like, map each source to an album, and press **Sync All**: only photos
that haven't been pushed yet go up.

```
Photos › Frames › Family ──┬──▶ Amazon Photos / Family
                           ├──▶ Google Photos / Family         (album made by Photo Syncer)
                           ├──▶ Pix-Star (kitchen frame) / Family, Family 2, …
                           └──▶ Folder / Dashboard / Family
~/Pictures/Travel ─────────────▶ Pix-Star (hallway frame) / Travel
```

> **Unofficial.** Photo Syncer isn't affiliated with or endorsed by Amazon, Google or
> Pix-Star. Amazon Photos and Pix-Star have no public API, so it uses the same web
> requests their websites make, with your own sign-in; if a site changes, that part may stop
> working until the app is updated. Use it with your own accounts, at your own risk.

## Features

- Sources: any album in the Photos library, including iCloud Shared Albums (edits included,
  iCloud-only photos downloaded; shared photos without an iCloud id are remembered by this
  Mac's local id, so a second Mac may re-upload them),
  or a folder and its sub-folders.
- Destinations: Amazon Photos, Google Photos, Pix-Star and local folders, with as many
  accounts per service as you like (for example two Pix-Star frames).
- Pushes only what's new, remembered per mapping; finds photos already in the destination on
  the first sync so nothing is uploaded twice.
- One setup shared by several Macs: keep the sync data in iCloud Drive, Dropbox or a shared
  drive, and every Mac knows what's already been synced.
- Pix-Star's 3,000-photos-per-album limit is handled by rolling over into `<album> 2`, `<album> 3`, ….
- Pix-Star album backup, with a list of the photos that aren't in a local folder.
- Updates itself (Sparkle): checks every hour, downloads a newer build and installs it when you
  quit, and holds a relaunch you ask for until a running sync finishes. **Settings › General** (⌘,)
  has **Automatically update** with **Check now**, **Get beta builds** and **Launch at login**.
- Auto-sync: each mapping can sync on its own every 15 minutes, hour, 6 hours or day. Closing
  the window leaves the app running in the menu bar so auto-sync carries on.
- Never deletes anything from a service.

## Install

Download [Photo-Syncer.dmg](https://releases.devonshirelabs.io/photo-syncer/Photo-Syncer.dmg), open it, and drag **Photo Syncer** to Applications. Available once the first stable release is out; until then, build from source.

## Using it

1. **Accounts › +**: add each account. Amazon and Pix-Star open a sign-in window inside
   the app; Google opens your browser (after the one-time setup below); a Folder account is
   just a folder on disk. Add a second Pix-Star account the same way: each account keeps its
   own sign-in.
2. **Sync › +**: pick a source (a Photos album, or a folder and its sub-folders), an
   account, and an album there, or create a new album.
3. Optional: **Settings…** in an account's ⋯ menu can downsize photos to a longest side
   and compress them (Light, Medium or Strong JPEG compression) before they're uploaded, per
   account. **Estimate Sizes** there adds up the albums that account syncs and shows roughly
   how big they'd be at each level. Settings apply to photos uploaded from then on.
4. **Sync All** (⇧⌘S). Each row shows what happened; the **Log** has the details.
5. Optional: **Auto-sync** in a mapping's ⋯ menu syncs it on its own (every 15 minutes, hour,
   6 hours or day), counted from its last sync on any Mac. It runs only while the app is open and
   the Mac is awake: closing the window keeps Photo Syncer running, with an icon in the menu bar
   (Open, Sync All, Stop, when the next auto-sync is, Quit). Turn on **Launch at login** in
   **Settings › General** to keep it going; **Show Dock icon** and **Show menu bar icon** are
   there too (with both off, closing the window quits). Auto-sync never asks anything: it skips
   a run while another Mac is syncing, skips Photos albums until you've allowed Photos access,
   and a big first sync still waits for you to choose how it starts.

### What counts as "new"

Each mapping keeps a ledger of the photos it has pushed (`ledger/<mapping>.json`). A photo
in the ledger is never sent again by that mapping, even if you delete it from the service.

On a mapping's first sync, Photo Syncer looks for photos already in the album:

- **Amazon** keeps the exact bytes, so files are matched by **MD5**; a folder of photos
  that was uploaded by hand is recognised even under different names. Amazon also refuses
  duplicates account-wide; when a photo is already in the account, Photo Syncer links it
  into the album's folder instead of uploading it again.
- **Pix-Star** and **Google** are matched by **file name** (Pix-Star renames uploads to
  `My_Photo_1234.jpg`; that's undone before comparing).

If more than 50 photos are still unmatched, the first sync stops and asks:
**Upload N Photos**, or **They're Already There**, which records everything currently in
the source as synced, so only photos added from now on go up. Use that when the album
already has the photos but they can't be matched (for example, a Photos album as the source
when the service was filled from exported copies).

### Service notes

| Service | How it talks to it | Notes |
| --- | --- | --- |
| Amazon Photos | The web API amazon.com/photos uses, with the in-app sign-in's cookies | Albums made from a folder ("smart" albums) are filled by uploading into the folder. Other albums get a `Photo Syncer/<album>` folder. Originals are uploaded untouched. |
| Pix-Star | pix-star.com's web-album pages and uploader, with the in-app sign-in's cookies | **A frame syncs at most 3,000 photos per album.** When an album is full, Photo Syncer creates `<album> 2`, `<album> 3`, … and carries on; add those to the frame's slideshow. Photos are downsized to 2048 px before upload (Pix-Star keeps small copies anyway); change it per account. Albums managed by a multi-frame account can only be uploaded to from that account. **Back Up an Album…** downloads an album to disk and sets aside the photos that have no match in a local folder. |
| Google Photos | The official Photos Library API | Since March 2025 apps can only add to **albums they created**, so create the album from Photo Syncer and pick it on the frame. Needs your own OAuth client (below). Uploads count against your Google storage: turn on **Compress photos** (and downsizing) in the account's settings to upload smaller copies. |
| Folder | Copies files | One sub-folder per album, plus `index.json` (newest first) so a dashboard can read one file. |

Amazon and Pix-Star have no public API; if either changes its website, uploads may stop
working until the app is updated. Nothing is ever deleted from a service: Photo Syncer only adds.

### Google Photos setup (once)

Google only lets apps upload with an OAuth client registered to someone, so you make your own:

1. In [Google Cloud Console](https://console.cloud.google.com/), create a project.
2. **APIs & Services › Library**: enable the **Photos Library API**.
3. **Google Auth Platform › Branding**: app name, support email and developer contact.
   **Audience**: External.
4. Choose how the app runs:
   - **Testing** (simplest): under **Audience › Test users**, add the Google account whose
     Photos you'll upload to. Google expires the sign-in every 7 days; Photo Syncer then says
     it's not signed in, and you click **Sign In…** again.
   - **In production**: Google requires a homepage and privacy-policy URL on a domain you
     own (Branding) before **Publish app** works. The sign-in then lasts.
5. **Clients › Create client**, type **Desktop app**. Copy the client ID and secret into
   **Accounts › Google Photos setup** in Photo Syncer. Google shows the secret only once; if
   it's lost, add a new one on the client's page.
6. Add a Google account and sign in. Google warns the app isn't verified (it's your own
   client): continue past the warning. *"Access blocked: … has not completed the Google
   verification process"* means the account isn't a test user (step 4).

Albums you made in Google Photos itself won't appear in Photo Syncer: create the album from
the mapping editor (**Create**), then choose it on your frame.

## Where things are kept

**Sync data** (default `~/Documents/Photo Syncer`, changeable in **Settings › Sync data**):

| File | What |
| --- | --- |
| `config.json` | Accounts, mappings, settings |
| `ledger/<mapping>.json` | What each mapping has pushed |
| `logs/<date> (<Mac>).log` | One log per day per Mac |
| `sync.lock` | Which Mac is syncing right now (only while it syncs) |

**This Mac only** (`~/Library/Application Support/Photo Syncer/`):

| File | What |
| --- | --- |
| `location.json` | Where the sync data folder is |
| `secrets.json` (mode 0600) | Google client secret and tokens |
| `md5-cache.json` | MD5s of source files, by path, size and date |

Amazon and Pix-Star sign-ins live in WebKit's per-account data stores on each Mac, and are
removed with the account. The whole sync data folder is about 1 MB for ten thousand photos.

### Using it on more than one Mac

1. On the first Mac, **Settings › Sync data › Change…** and choose a folder every Mac can
   reach (iCloud Drive, Dropbox, a shared drive). The settings and history move there.
2. On each other Mac, install Photo Syncer, choose the same folder, and pick **Use the
   Settings There**. Then sign in to each account once (sign-ins aren't shared), and for
   Google, paste the client ID and secret into Google Photos setup again.

What makes this work:

- **Photos are recognised by their iCloud Photos id**, which is the same on every Mac using
  the library, so a photo synced from one Mac counts as synced on the others. Albums are found
  by iCloud id too, falling back to their path ("Frames › Family"). Without iCloud Photos, a
  Photos album's history only applies to the Mac that synced it (**Settings › This Mac** says which).
- **Folder paths are stored relative to your home folder** (`~/Pictures/Frames`), so they work
  on a Mac with a different user name, as long as the folder is in the same place.
- **One Mac syncs at a time.** The syncing Mac writes `sync.lock` and touches it every minute;
  another Mac that tries to sync is told who's syncing, and can sync anyway (for a lock left by
  a Mac that crashed). A lock untouched for 10 minutes is ignored. With a cloud-synced folder
  the lock takes as long as the folder does to appear on the other Mac, so the ledgers also
  merge when saved: neither Mac can drop the other's progress.
- Settings changed on one Mac are picked up by the others when their window comes forward
  or they start a sync.

Set `PHOTO_SYNCER_HOME=<folder>` to run the app with everything (sync data and this Mac's
files) in one throwaway folder.

## Publishing and updating

The app updates itself with Sparkle 2 from `https://releases.devonshirelabs.io/photo-syncer/appcast.xml`
(set in `Resources/Info.plist`, with the public key that checks each download). It looks at
launch and every hour, downloads a newer build and installs it when you quit. If a sync is
running when you choose to relaunch, the relaunch waits until it ends. **Get beta builds**
(Settings › General) also takes builds published to the beta channel.

**Publish** (on the Mac you build on): commit your changes, then run `scripts/release.sh`
(optionally `--notes "What changed"`; the notes default to the commit titles since the last
release). It builds the app, hands it to the publish kit in the devonshire-labs repo
(`DEVONSHIRE_LABS_DIR`, default `~/Projects/devonshire-labs`, with its R2 credentials set up),
which packs the disk image and updates the appcast, then tags the commit `v<version>-<build>`
(pushed to `origin`; a failed push only warns). The **build** number is the git commit count,
and it's what decides "newer"; the version (the `VERSION` file) is only shown. The script
refuses to run with uncommitted changes, so commit before releasing again. It also stops when the
kit copy in `Sources/DevonshireKit` is out of date (`scripts/sync-kit.sh --check`): run
`scripts/sync-kit.sh` and commit the copy first. If you track the project in Handoff, an
after-merge step that runs `./scripts/release.sh` publishes each merged change.

Things to know:

- Updates aren't notarized (that needs a Developer ID; see Building).
- With ad hoc signing, macOS asks for Photos access again after every update, because each
  build has a new signature. Signing every build with the same certificate avoids that on the
  Mac that has it (`scripts/make-signing-cert.sh`).
- Sparkle isn't started outside a built `.app` (`swift run`, tests, snapshot mode).

## Building

Needs the Xcode Command Line Tools (Xcode itself is optional) and macOS 14 or later.

| Command | What it does |
| --- | --- |
| `scripts/test.sh` | Runs the tests (Swift Testing). |
| `scripts/build-app.sh [--install] [--open]` | Builds `build/Photo Syncer.app`, optionally installs or opens it. |
| `scripts/make-dmg.sh` | Builds the app and `build/Photo-Syncer-<version>.dmg`. Arranging the DMG window needs permission to control Finder (asked once). |
| `scripts/release.sh [--notes "…"]` | Builds the app from the committed code, publishes the disk image and appcast to releases.devonshirelabs.io (kit: `release/publish.js` in devonshire-labs), and tags the commit. See Publishing and updating. |
| `scripts/make-signing-cert.sh` | Once per Mac without an Apple certificate: adds a self-signed code-signing certificate to your login keychain, so the Photos permission survives rebuilds. |

With only the Command Line Tools, the macOS 27 SDK's SwiftUI needs a macro plugin that ships
with Xcode, so the scripts build against the newest macOS 26 SDK instead (`choose_sdk` in
`scripts/common.sh`). Signing uses a Developer ID or Apple Development certificate if the
keychain has one, then the self-signed one `scripts/make-signing-cert.sh` creates, else ad hoc.
`scripts/release.sh` always signs with the self-signed one, so an update keeps its Photos access.
With ad hoc signing macOS asks for Photos access again after each rebuild; run
`scripts/make-signing-cert.sh` once to keep the permission across rebuilds.

`PHOTO_SYNCER_SNAPSHOT=<folder>` makes the app draw each pane, each Settings tab and the
collapsed sidebar, in light and then dark (`-dark` names), then the Sync pane after syncing
everything, into PNGs and quit, for checking the UI from a script; the updater does nothing in
that mode.

The sidebar, the Settings panel, the palette and the glyphs come from the shared Devonshire Labs
UI kit (`kit/` in the devonshire-labs repo). `scripts/sync-kit.sh` copies it into
`Sources/DevonshireKit` (it finds the repo the way `scripts/release.sh` does: `DEVONSHIRE_LABS_DIR`,
default `~/Projects/devonshire-labs`); `scripts/sync-kit.sh --check` lists what differs. Never edit
that copy: change the kit, then sync and commit the copy.

### Code

- `Sources/PhotoSyncerCore`: no UI.
  - `Models/Config.swift`: accounts, sources, destinations, mappings.
  - `Sources/`: folder and Photos-album sources (PhotoKit), and the upload payloads (JPEG conversion, downsizing).
  - `Services/`: one client per service, behind `RemoteService`.
  - `Sync/SyncPlanner.swift`: what's new, matched, or to upload (pure, tested).
  - `Sync/SyncEngine.swift`: runs a mapping, Pix-Star overflow, backups, the log.
  - `Sync/AutoSyncSchedule.swift`: which mappings auto-sync is due for (pure, tested); the app's
    once-a-minute timer is in `AppModel`.
  - `Store/`: where files live (`Storage`: sync data folder versus this Mac's folder, moving
    between them, the `SyncLock`), and the per-mapping `Ledger` (merged on save).
- `Sources/PhotoSyncer`: the SwiftUI app (the kit's sidebar beside each pane, in `App.swift`), in-app
  sign-in (`Auth/WebSessions.swift`), Google OAuth hand-off, Settings (`Views/SettingsView.swift`: the
  kit's panel with General, Sync data and This Mac), and `Updater.swift`: a thin Sparkle wrapper (the
  two switches, where the updater is for the General tab's help text, the beta channel, and holding
  an update's restart while a sync runs).
- `Sources/DevonshireKit`: the shared UI kit, copied in by `scripts/sync-kit.sh`. Don't edit it here.
- `scripts/release.sh`: hands the build to the publish kit. `VERSION` holds the version number.
- `Tests/PhotoSyncerCoreTests`: matching, page and response parsing (fixtures modelled on
  pix-star.com markup and Amazon responses, with made-up ids), the engine end to end against a
  fake service.
- `Tests/PhotoSyncerTests`: the app's own logic that needs no window (how Sparkle's errors map to
  the update help's outcomes).

## Contributing

Issues and pull requests are welcome. Run `scripts/test.sh` before sending a change; pull requests run it on GitHub's macOS runner too (`.github/workflows/ci.yml`). If a
service changes its website, start by updating the test fixture to the new markup or
response, then the parser. Never commit real account ids, cookies, tokens or photos.

## License

[MIT](LICENSE)
