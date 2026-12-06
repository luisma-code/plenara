# Plenara storage migration

December 5, 2026. **The project-owned migration is in place, but full compliance and the final Release check are blocked by protected/shared macOS storage.**

## What moved

Verified internal originals occupying **4,353,880,064 allocated bytes (4.35 GB / 4.06 GiB)** were removed after copy verification and consumer checks. This measures removed file allocation, not isolated net APFS capacity reclaimed. Shared extents, snapshots and concurrent system activity affect actual free space. At 9:51 p.m. PST, the system volume still had only about 110 MiB available.

| Content | Removed internal allocation | External location |
| --- | ---: | --- |
| Checkout, Git history, tracked assets, archive, reports and media | 205 MB | `projects/plenara/workspace` |
| Older SE simulator profile and saved app state | 2,269 MB | `projects/plenara/legacy-simulator-devices` |
| Node/Python runtime and dependencies | 1,337 MB | `shared/tools/codex-runtimes` |
| Playwright browser/media cache | 311 MB | `Caches/ms-playwright` |
| Shared Python bytecode cache | 161 MB | `Caches/com.apple.python` |
| Homebrew cache and logs | 61 MB | `Caches/Homebrew`, `Logs/Homebrew` |
| XcodeGen, compiler caches, API keys and small profile/cache metadata | 10 MB | Shared tools, caches and credentials |

Locations in the table are below `/Volumes/MacExt/DeveloperData`. The original workspace path remains a compatibility link; Git still tracks real files in the external checkout. The latest usable signed build, **1010 using iPhone SDK 27.2**, remains in external `projects/plenara/build/testflight`; phone and simulator build outputs are external too. No production Swift code, journal identity or build number changed.

## Storage verification

- Verified the mounted volume UUID: `2B4972AC-6571-4862-9042-46B7AB6006A2`.
- Compared file bytes, modes and symlink targets before cutover, and checked that sources remained stable during copying. Credentials were compared privately in memory, without retaining their values or hashes.
- Ran Git integrity checks, decoded and verified all 926 archived members, decoded 110 PNGs, generated the actual Xcode project and completed a Release simulator build.
- Reopened the SE's existing journal in the app. It opened writable, and both saved journal files remained byte-identical. Its internal original was then removed. One unreadable, disposable 60-byte OS location cache was excluded; app state was preserved.
- Exercised external Node, Python, NumPy, Pillow, Sharp, XcodeGen, Chrome and FFmpeg. Six Chrome journeys passed before the system disk became critically full. A WebKit page roundtrip was not established; its copied bytes and executable/framework loading were verified.
- Completed a signed export using the explicitly external signing key, then authenticated an App Store Connect read through the preserved alias before removing the internal keys.
- Checked historical simulator app containers by bundle identifier. Every discovered Plenara container resolves to MacExt. The older BB profile's metadata was consumed by CoreSimulator and booted; an app reopen there was not established.

Future owned writes are routed by `tool/storage_paths.py`: build/export products, temporary files, bytecode, package caches, XcodeGen cache, browser profiles, logs and signing-key references. Shared aliases are checked by their physical destinations. The source-only launcher checks the drive before invoking developer-tool shims. Real wrong-volume and missing-volume controls fail without creating fallback directories.

**All 19 tooling tests pass.** Three isolated faults were rejected, including a non-atomic launcher replacement. An actual hard-link fixture distinguished the correct 8,192-byte union from a broken 16,384-byte count. Xcrun's explicit external cache was exercised with a real compiler lookup; its cache-file symlink approach was rejected after the tool atomically replaced it.

Xcode distribution logs now start directly on MacExt, confirmed by a real export. Its automatic failure collector was observed launching an internally cached shim, so the runner now retains xcresult evidence and collects bounded additional logs/screens directly to external storage while preserving the original failure status.

## Release verification is not green

`bash tool/precheck.sh` was run. The preserved initial run records **59 passed tests**, a Files-picker failure and an explicitly canceled active test. A focused diagnostic run saved the backup successfully, then failed while the restore picker remained at **LOADING**, confirmed by its captured hierarchy. Xcode reported **ENOSPC** in a system temporary directory. A later Chrome recheck also failed with ENOSPC while creating its native socket directory, despite its external profile directory.

The shared simulator registry and service changed during this work. Subsequent diagnostic collection found the dedicated device shut down. These runs do not establish a product regression or a successful final precheck. I stopped repeating them while the host remained critically full. Test assertions were not weakened.

## Exact blockers and prepared administrator step

**The verified original Xcode and Chrome bundles still occupy 5,591,777,280 allocated bytes (5.59 GB) in `/Applications`.** This development account is not an administrator. macOS ownership prevents their removal; this is not a session sandbox restriction.

Close Xcode, Chrome and active builds first. From a Terminal in an **administrator account**, run:

```sh
sudo /Volumes/MacExt/DeveloperData/shared/tools/codex-runtimes/codex-primary-runtime/dependencies/python/bin/python3 -B /Volumes/MacExt/DeveloperData/projects/plenara/workspace/plenara/tool/finish-protected-storage.py
```

The prepared script rechecks the drive, refuses open consumers or changed copies, verifies signatures and all recorded bytes, installs compatibility links, exercises the original tool paths, then removes the originals. It also refreshes the source launcher as the development user. The existing launcher is intact; its most recent refresh was blocked by the full system disk.

A fresh recheck confirmed that both Xcode trees still match their frozen byte/mode/link manifest and the external Xcode signature passes. Both Chrome trees also match their manifest, but its external copy has Finder metadata that strict signing rejects. The metadata was preserved privately on MacExt; macOS rejected its removal even though this account owns the copy. The administrator script includes that narrowly scoped repair before signature verification, following [Apple QA1940](https://developer.apple.com/library/archive/qa/qa1940/_index.html). This repair is prepared, not yet proven successful.

**Additional shared storage remains internal:** root-owned simulator dyld caches (about 3.04 GiB measured), developer disk images, Apple-managed installed runtime assets, macOS signing keychains and native security/network temporary files. Project output settings do not relocate these stores. Active Codex application caches were inventoried, not moved while their writers were running. Safely relocating those shared OS/application stores requires an appropriate maintenance boundary and administrator access; this migration does not claim an exception to the global rule.

The full Release gate must be completed after the system disk and shared simulator are stable. The administrator cleanup is the concrete blocked step; no further credentials or passwords should be sent in chat.

## Records

[Move receipts and allocation totals](migration.json), [storage fault controls](storage-calibration.json), [allocation control](allocation-calibration.json), [historical app containers](historical-app-containers.json), [initial native result](initial-native-summary.json), [focused Files result](files-native-summary.json), [restore-picker hierarchy](files-restore-failure.txt), [native picker during loading](files-picker-loading.png), [signed package metadata](package.json).

Full copy manifests, failed hypotheses, logs and immutable xcresult bundles remain on MacExt under `projects/plenara/storage-migration/2026-12-05` and `projects/plenara/build`. Temporary export/package copies and attachment working buffers are consolidated separately from those records.
