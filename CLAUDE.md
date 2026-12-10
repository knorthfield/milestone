# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## The app

Milestone is an iPhone app (iOS 26+, portrait) for UK drivers. It records each drive automatically
from location and motion, shows each drive with "Personal" and "Business" buttons, and calculates
the claim at the HMRC approved mileage rates. When a month is complete, it makes a PDF report that
the driver sends by email with one tap.

- Open source, MIT licence. Sold on the App Store at £0.99.
- All data stays on the phone. There is no server and no account.
- The approved build plan is in
  `~/.claude/plans/automatic-mileage-tracker-like-reflective-wozniak-of-fa480474-0982-41ac-83ab-375492835074.md`.

## Structure

- `Milestone/Model/JourneyDetector.swift`: a Codable value-type state machine. Location samples go
  in, journeys come out, each with its route (one `RoutePoint` each 50 m). All thresholds (driving
  speed, stop radius, stop time) are constants here.
- `Milestone/Model/LocationRecorder.swift`: the only type that uses CoreLocation and CoreMotion.
  Parked: significant-location-change monitoring only, which also makes iOS start the app again.
  After a wake, or when the app comes to the front, GPS is on for 3 minutes ("watching") and its
  samples go to the detector. GPS stays on during a drive and until the journey has its place names,
  because iOS suspends the app when GPS stops. CoreMotion deletes a journey made on foot, and gives
  a cycle ride to the bicycle (or deletes the ride when the driver has no bicycle).
- `Milestone/Model/MileageRates.swift`: the HMRC table and `claims(for:vehicles:)`. The band is
  counted in date order across all cars and vans, so a claim depends on the earlier journeys.
- `Milestone/Model/Store.swift`: `@MainActor @Observable` state, saved as JSON in Application
  Support. `claims` is calculated again at each save. The route of a journey is not in `Journey`:
  it is in its own file, `store.json-routes/<journey id>.json`, so that `store.json` stays small.
- `Milestone/Model/MonthlyReport.swift`, `ReportPDF.swift`: the report rules and the A4 PDF.
  `Month` and all report dates use UK time (`MileageRates.ukCalendar`), not the phone's time zone.
- `Milestone/Model/ReportNotifier.swift`: the app cannot run code at the end of a month. When the
  current month is complete, the notification is scheduled for 09:00 on the first day of the next
  month, and it is removed if a new drive arrives that is not classified.
- `Milestone/Views/`: `JourneyListView` (main screen), `JourneyDetailView`, `JourneyMapView` (the
  route map in each list row and on the detail screen), `ReportView` (PDF, Mail, share),
  `SettingsView`, `VehicleEditView`, `OnboardingView`.
- The start argument `-demoData` gives example data in a temporary store (`DemoData.swift`).

## Decisions

- No Xero connection. Xero has no public API for mileage claims (Xero Expenses has no API, and
  `ExpenseClaims` stops in February 2027). The only API route is a bill to the driver, which Kris
  refused on 2026-12-06. The PDF report replaces it. The report can go to the Xero bills email
  address; confirm that address in Xero before the app or its store text depends on it.
- The driver's own vehicles only (car, van, motorcycle, bicycle). No company cars and no advisory
  fuel rates. A vehicle has only a type (for the rate) and a free name.
- iOS cannot send an email without the driver's action. The report opens in a Mail screen that is
  already filled in, and the driver taps Send. The share sheet is the alternative.
- Each drive shows a map of the driven route (Kris, 2026-12-10: the addresses alone were not
  clear). The route stays on the phone and is not in the PDF report. A drive that was recorded
  before this change has no route and shows only the start and the end.
- Not in version 1: manual journeys, merge or split of journeys, automatic classification,
  iCloud sync, CSV export.

## HMRC rates

Approved mileage rates, by tax year (6 April to 5 April):

- From 6 April 2026: cars and vans 55p for the first 10,000 business miles, then 25p.
- Before 6 April 2026: cars and vans 45p, then 25p.
- Motorcycles 24p. Bicycles 20p. No band for these.
- The 10,000-mile band counts all of a person's cars and vans together.

Source: gov.uk "Travel — mileage and fuel rates and allowances" (updated 21 May 2026). Read it
again before you change a rate.

## Build and test

- `project.yml` is the source of truth. `Milestone.xcodeproj` is generated and git-ignored.
- `scripts/build.sh`, `scripts/run.sh`, `scripts/test.sh`. The scripts always exit 0: read the
  output (`** BUILD SUCCEEDED **`, `✘`, `** TEST FAILED **`). Do not chain a commit after them
  with `&&`.
- One test: `scripts/test.sh -only-testing:MilestoneTests/<suite name>`.
- Tests use Swift Testing. `ukDate` and `journey(on:miles:…)` in `MileageRatesTests.swift` are the
  shared test helpers.
- `scripts/run.sh -demoData` starts the app with example data. `simctl` cannot tap, so to test the
  real store, write `store.json` into the app container (`xcrun simctl get_app_container <udid>
  com.krisnorthfield.milestone data`, then `Library/Application Support/`).
- A drive in the simulator: `xcrun simctl privacy <udid> grant location-always
  com.krisnorthfield.milestone`, then `xcrun simctl location <udid> start --speed=15 --interval=1
  <lat,lon> <lat,lon>`. The journey appears 5 minutes after the route ends.
- The simulator cannot test the background start after iOS closes the app, CoreMotion data or
  Mail. Those need a real iPhone.
- Xcode 27.1 has no Simulator app. The simulator window is DeviceHub
  (`Xcode.app/Contents/Applications/DeviceHub.app`).
- If `xcodebuild` or `simctl` stays idle at 0% CPU, CoreSimulator is stuck: restart the Mac.
- The structure follows `~/Developer/rapporteur`. No other project in `~/Developer` uses
  CoreLocation, CoreMotion or background location.
