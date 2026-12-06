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

## Decisions

- No Xero connection. Xero has no public API for mileage claims (Xero Expenses has no API, and
  `ExpenseClaims` stops in February 2027). The only API route is a bill to the driver, which Kris
  refused on 2026-12-06. The PDF report replaces it. The report can go to the Xero bills email
  address; confirm that address in Xero before the app or its store text depends on it.
- The driver's own vehicles only (car, van, motorcycle, bicycle). No company cars and no advisory
  fuel rates.
- Not in version 1: manual journeys, merge or split of journeys, route maps, automatic
  classification, iCloud sync, CSV export.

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
- One test: `scripts/test.sh -only-testing:MilestoneTests/<suite or function name>`.
- Tests use Swift Testing.
- Xcode 27.1 has no Simulator app. The simulator window is DeviceHub
  (`Xcode.app/Contents/Applications/DeviceHub.app`).
- If `xcodebuild` or `simctl` stays idle at 0% CPU, CoreSimulator is stuck: restart the Mac.
- The structure follows `~/Developer/rapporteur`. No other project in `~/Developer` uses
  CoreLocation, CoreMotion or background location.
