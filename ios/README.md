# Native Plenara

SwiftUI iPhone app, iOS 18+. Product behavior is owned by the
[approved design](../design/relationship-app.md). No packages or paid services.

## Build and verify

Xcode 27.2 (iOS 27.2 SDK) and XcodeGen are available on this Mac. Run from the repository root:

```sh
bash tool/precheck.sh
```

The native gate builds the actual app in Release for the active simulator architecture, runs XCTest persistence and
relationship/reminder checks, then XCUITest journeys on a dedicated iPhone 16
Pro simulator. `ENABLE_TESTABILITY=YES` is used only for simulator test builds;
compiler optimization remains Release. `tool/test-native.sh` accepts ordinary
`xcodebuild` test-selection arguments. `tool/simulator_config.py` owns the
dedicated simulator ID and device set; `PLENARA_SIMULATOR_ID` and
`PLENARA_SIMULATOR_SET` select another explicit simulator and set. The combined precheck also repeats native import with broad Contacts access denied.
Use `PLENARA_CONTACTS_DENIED=1` with `tool/test-native.sh` for that mode.
It samples app RSS and stops it above 512 MiB; this is a
bounded safeguard, not proof of device memory behavior or absence of leaks.
It terminates the app it started. Test results and builds are under `.build/`;
local logs are under `.tmp/`. Each run replaces the owned simulator UI-test
runner installation and executes the architecture-specific `.xctestrun` manifest
with verified Release product paths. The recorded test context hashes both test
executables. A result with zero executed tests is rejected; the runner and app
are stopped at cleanup.

The simulator-only launch arguments `--ui-testing --reset --demo` provide
fictional people for UI checks. `--dark` supplies an actual dark trait for
render verification, and `--dated-demo` adds a fictional birthday/follow-up. `--reset` touches only the isolated UI-test
journal. `--contact-fixture` seeds one fictional system contact only on a
simulator with pre-granted contact access. These paths are not compiled into
the physical-device binary. Production opens an empty journal.

## Home follow-ups

The [approved Home design](../design/relationship-app.md#home) is implemented by
`Journal.followUpCandidates`, `FollowUpSelection`, `HomeView` and
`HomeFollowUpViews`. The due-only filter preserves `rankedSuggestions` ordering;
All suggestions adds closeness-led starting invitations and explicit growth/care
without inventing history or turning on reminders. Shared suppression includes
seven-day recent-connection cooling for optional invitations and all event guests.
Relationship tabs, combined filters and custom sorting are UI choices stored in
`UserDefaults` under `home.selection`; they do not change journal schema/storage.
Simulator UI tests use `home.selection.ui-testing` and clear only that key on
`--ui-testing --reset`. `--home-demo` supplies the approved preview's fictional
people; `--home-mixed-demo` adds factual due reminder examples. These flags are
simulator-only. [Implementation evidence](../verification/compact-home/update.md).

The notification schedule reserves one slot for the weekly invitation and selects
the nearest 47 birthday/follow-up dates together. A distant birthday cannot
displace an earlier dated note; reopening refreshes that finite horizon.

## Organizing people

People → **Organize** supports Together (search, select, then apply shared
attributes) and Quick sort (one attribute per pass, with Not set only and Skip).
Together defaults to Needs assessment only, with Any detail or a specific
missing dimension. Quick sort defaults to Not set only for its chosen dimension.
Both can show everyone again; assessment derives from saved classification
values, with no new journal fields or migration.
The [approved design](../design/relationship-app.md#people) defines selection,
No change, add/remove connection labels, and Undo semantics. Both modes use
`JournalStore.organize`; all selected edits persist in one atomic write. Undo
uses a short-lived receipt of changed fields, never a whole-person snapshot.
It refuses conflicts, preserves unrelated newer edits, and is cleared by a
successful backup restore. No contact import identity or journal schema changes.

## Quick logging

Home’s **Log contact → One person** opens a searchable people list. A person’s page and
History use the same editor. Called, Texted, and Met select the channel directly;
Another way keeps video calls, voice notes, and email available. Today and
Connected are the defaults. Notes are optional and editable with the standard
keyboard, including system dictation when enabled on the iPhone. Plenara does
not record audio, request speech access, or call an AI service. Simulator checks
verify text entry and persistence; they do not prove microphone dictation on a
physical device. The Connected / Reached out control preserves the distinction
between a catch-up and unanswered outreach.

## Relationship follow-through and shared events

The [approved product behavior](../design/relationship-app.md#following-through-and-social-events)
owns Home outreach, optional rhythm setup, next-time memories, and shared social events.
`ReachOutButton` uses the same contact routes on Home and a person’s page.
Its selected route waits for the chooser’s dismissal before opening the external app.
A persisted draft is separate from confirmed history; background/active scene events
only offer review. Apple's [URL completion](https://developer.apple.com/documentation/swiftui/openurlaction/callasfunction(_:completion:))
indicates whether the URL can open, never whether contact occurred.

`JournalStore.save` commits one shared moment and all guest references atomically.
`participantIDs` is the common membership path for history, last connection, outreach,
ranking, validation, editing, deletion, and export. Removing a person retains other
attendees’ shared event. Rhythm setup and thread actions use the same atomic store;
Undo receipts contain only changed rhythm fields.

The simulator-only `--rhythm-demo` supplies fictional people without configured rhythms.
`--contact-demo --contact-handoff-fixture` replaces only the external URL boundary;
UI tests drive real background/foreground events, confirmation, storage, and reopening.
`--contact-unavailable-fixture` makes that boundary reject the request. None of these
paths or flags is compiled into the physical-device app. They do not send messages
or establish that an external communication was delivered.

## Data

The live file is `Application Support/RelationshipJournal/journal-v1.json`.
The independent-attributes update keeps this exact file and app identity;
imported people do not need to be imported again. `JournalStore.readJournal`
is the shared old/new decoding, migration, and validation path for startup,
backup import, and recovery. New attributes decode optionally. The original
bytes are not rewritten on open. The first edit retains a protected
`.before-relationship-update` copy which later saves never replace; Settings
can recover it after confirmation. The frozen fictional build-1001 journal and build-1007 model export in
`PlenaraTests/Fixtures/` exercise upgrade preservation in unit tests; the build-1001
fixture is also driven through the native UI. Fixtures are packaged into test
bundles only, never the production app.
Additive optional workflow fields preserve old single-person moments. The first successful
edit of a pre-workflow file retains `.before-workflow-update` bytes, independently of
the earlier relationship recovery file. Settings can recover either after confirmation.
The journal schema number, bundle identity, and file path remain unchanged.

This distinct path does not read or migrate the previous app’s planner data.
Writes are atomic, protected until the first device unlock, and retain one
previous save. A damaged file is left untouched and editing is blocked until
recovery. Settings can restore an exported JSON backup or recover the previous
local save after confirmation. Readable exports are additional convenience;
restoration uses the complete JSON representation. Startup and restore use the
same structural validation, with no restore-only byte limit that could reject
a backup exported by this app. Large journals are decoded in memory.

Contacts are selected through Apple’s picker without requiring broad access.
Reimport is manual, reviewed, and preserves relationship notes/history.
No Contacts writes, analytics, remote model calls, or account service exist.
When deliberately separate people share a selected contact ID, reimport requires
an explicit link even if the contact’s name and communication details changed.
Logs record operations/errors without personal content.

## Delivery

For remote delivery, use **TestFlight** through the existing Plenara App Store
Connect app and its enrolled internal group. `bash tool/deploy-testflight.sh`
archives optimized Release code, exports an App Store Connect IPA, validates,
uploads it, waits for Apple processing, assigns the exact build to the existing
internal group, and confirms `IN_BETA_TESTING`. This is the standing delivery
default after validated app changes; no repeat permission is needed. It uses the
existing API key outside the repository. Run precheck and commit/push first.
For readback or resuming an already uploaded build:

```sh
python3 tool/testflight.py status 1000
python3 tool/testflight.py release 1000
```

The helper reads back bundle identity, the internal group, owner enrollment,
exact build number, version 1.0.0 for iOS, processing status, group assignment,
and beta availability. Do not equate upload completion with availability.
The release waiter has a 20-minute ceiling and reports a processing blocker
instead of claiming success. It refreshes API authentication on every read.
Change the version check deliberately when releasing another marketing version.
A future upload needs a new build number; do not upload the same build twice.
Build/export/upload logs stay under `.tmp/testflight/`; the IPA is ignored
under `.build/testflight/export/`. TestFlight installs remotely through Apple's
app; no physical-phone testing or automatic launch is performed.

`tool/deploy-phone.sh` is the direct-install alternative when the phone is
reachable. It builds an optimized signed iPhone artifact using the
existing team, app identity, and configured App Store Connect key. Credentials
remain outside the repo. It installs to Luis’s configured iPhone without
launching. No tests or probes are run on the phone. The configured device is
Aluminum Monster, CoreDevice ID `D79FABC7-9CA8-5170-AF1F-58FB541002B6`.

The bundle identifier remains `com.plenara.plenaraApp`; installation replaces
the old executable while the new journal uses a fresh storage path. There is
no automatic import of archived planner data. The archive is never active
source or guidance.

## External development storage

The physical checkout, including `.git`, tracked assets, the frozen archive,
reports and verification media, lives at
`/Volumes/MacExt/DeveloperData/projects/plenara/workspace/plenara`. The original
`~/Documents/code/plenara` parent is a compatibility symlink. This keeps tracked
data and Git history off the system drive without replacing tracked files with
external-only links. The source-only `~/Documents/code/plenara.sh` launcher
checks the mounted volume identity before entering the checkout, and works from
any directory. For example, `~/Documents/code/plenara.sh bash tool/precheck.sh`.
Regenerate it with `python3 -B tool/storage_paths.py install-launcher`.

`tool/storage_paths.py` owns storage paths and environment settings. Shell,
Python and Node entry points use it before producing output. It routes temporary
files, Python bytecode, browser profiles, package caches, XcodeGen's cache and
build outputs to MacExt, and rejects internal checkout/tool paths. Shared tools
(Xcode, Chrome, XcodeGen and the Node/Python runtime) live under
`/Volumes/MacExt/DeveloperData/shared/tools`; shared caches use
`/Volumes/MacExt/DeveloperData/Caches`. Inline shell Python was extracted into
source files so the shell does not stage large here-documents internally.
The source-only launcher bootstraps with the external Python executable before
any Apple tool shim runs. `xcrun_db` explicitly selects an external cache,
verified with `xcrun --show-cache-path` and a real SDK compiler lookup; `TMPDIR`
alone does not redirect that cache. Shell entry points locate themselves
without invoking Git or Python shims before storage configuration.
Xcrun atomically replaces a cache-file symlink, so a file alias is not used for
its future writes. The explicit environment setting is required. Xcode's automatic
failure-diagnostic helper was observed launching a shim without that override.
The runner disables that automatic collector, retains the complete xcresult,
and uses `tool/collect-simulator-failure.py` for bounded log and post-run screen
collection directly into external `logs/native-failures`. Test failures retain
their original exit status even if extra evidence collection fails.
The resolver also checks the actual destinations of shared cache, log,
DerivedData, device-support and signing-key aliases. Signing and App Store
Connect use the explicit external key path; the original private key aliases
remain compatible. Credential copies were compared privately in memory, then
verified with a real signed export and authenticated build-status read before
their internal originals were removed.

`.build` resolves to `/Volumes/MacExt/DeveloperData/projects/plenara/build` and
`.tmp` to `/Volumes/MacExt/DeveloperData/projects/plenara/tmp`. The mounted drive
UUID is `2B4972AC-6571-4862-9042-46B7AB6006A2`. A missing drive must fail rather
than recreate output internally. Previous external paths are compatibility links
to the same working directories, not retained build copies.

`tool/simulator_config.py` owns the default iPhone 16 Pro on iOS 27.2:
`24BF69CD-E43A-4D88-80ED-BBCFD6798C32`, in the external device set
`/Volumes/MacExt/DeveloperData/projects/plenara/simulators`. All native runner,
cleanup, memory-guard and calibration calls use that set. Xcode receives the
same set through its verified `DVTSimulatorSetLocation` option.

The older iOS 26.5 compatibility simulator remains
`BB42F29A-928B-4B9E-BD39-160B70249D4F`, in the system device set with its data
linked to MacExt after an offline byte-verified copy and successful boot. The
smaller iPhone SE (3rd generation) remains
`A7DB6C2C-908E-40CB-AB9D-63270EB0275B` in the system set. Both complete profile
directories, including metadata and app state, resolve through compatibility
links to `projects/plenara/legacy-simulator-devices` on MacExt. Set both simulator
overrides explicitly when selecting one of those targets.

With Xcode 27.2, external simulator creation and boot succeed. The SDK rebuild's
[verification record](../verification/sdk27/update.md) records consumer checks
and cleanup. The native runner requires both the profile and data on MacExt.
The former release-specific internal simulator override has been removed.

Xcode 27.2's Foundation exporter ignores `TMPDIR` for its temporary distribution
log bundle. The deploy helper sets `-IDEDistributionLogDirectory=PATH` and
`-IDEDistributionDirectory=PATH` before export, with absolute external paths.
The equals syntax is required; separate option/value arguments are rejected.
An actual signed build-1010 export verified that the log bundle was created
directly on MacExt. After export exits, `tool/retain-distribution-logs.py` rejects
an internal source and verifies every copied entry during external consolidation.
Apple's security and network components still use macOS-managed per-user
temporary files (`cms~~~*` and `CFNetworkDownload_*.tmp`) during export; those
were observed in the actual distribution logs. The directory options above do
not relocate that OS-managed storage. It cannot be moved while other applications
are writing to it. This remains a platform storage boundary, alongside Apple's
protected installed simulator runtime images; it is not an approved exception
to the all-data rule.
The SDK gate separately checks the final IPA metadata and actual executable load
commands before Apple validation/upload.

The December storage migration is not yet fully complete. See the
[storage report](../verification/storage-migration/report.md) for protected
originals and remaining OS-managed stores. `tool/finish-protected-storage.py`
requires an administrator account, refuses active consumers or changed copies,
and preserves forbidden Finder metadata privately before removing only those
attributes from the external Chrome copy. This follows
[Apple QA1940](https://developer.apple.com/library/archive/qa/qa1940/_index.html);
strict signatures must pass before originals are removed. The current account's
metadata-removal attempt was denied by macOS, so this repair is not yet verified.
