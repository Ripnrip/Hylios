# Scan Experience: Viewer + History + Estimates — 2026-10-17

HAB-1082 · branch `feat/swiftui-revival`

## Goal
Post-scan is no longer share-or-nothing. Common-sense loop: scan → view it → keep it → understand it.

## Phases
- [x] 0. Fix Crystallizing hang (HAB-1080, commit 509fb78)
- [x] 1. `RoomEstimate` — pure, testable math from CapturedRoom structures
      (floor area, W×D×H, wall surface, door/window/opening counts)
      NOTE: iOS 26 SDK has no `.structures` — walls/doors/windows/openings/floors
      hang directly off CapturedRoom; extents derived as AABB over surfaces.
- [x] 2. `ScanRecord` + `ScanStore` — Documents/Scans/*.usdz + index.json,
      @MainActor @Observable, add/delete/rename, load on init
- [x] 3. `QuickLookView` — QLPreviewController representable (3D + AR placement)
- [x] 4. ScanModel.export → persist to store, attach estimate + record
- [x] 5. ScanDoneView → "View in 3D" sheet + inline estimate card
- [x] 6. `ScanHistoryView` (list, swipe-delete, empty state) + `ScanDetailView`
      (QuickLook, breakdown, rename, share, delete) — entry card on ScanHub chooser
- [x] 7. Unit tests for RoomEstimate math (XCTest, existing target)
- [ ] 8. Unit tests green → device build → install on iPhone (7) → on-device verify

## Non-goals
Object Capture history, iCloud sync, export formats beyond USDZ.
