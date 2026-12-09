# LabToDaily

Privacy-first iOS app that turns your existing lab results and wearable data into clear, daily actionable protocols.  
All health data stays on-device. No backend in v1.

## Features (current prototype)

- HealthKit integration (steps, sleep, HRV, workouts)
- Manual lab entry (ApoB, HbA1c, hs-CRP, Vitamin D, and more)
- On-device rule-based daily recommendations (up to 3)
- Local storage only

## Setup

1. Clone the repo
2. Open in Xcode (requires macOS)
3. Add the HealthKit capability
4. Add the privacy usage descriptions (see below)
5. Run on a real device

### Privacy Usage Descriptions

Add these in the target’s Info tab:

- **Privacy - Health Share Usage Description**  
  LabToDaily reads your steps, sleep, HRV, and workouts on-device to generate daily protocols. Nothing leaves your phone.

- **Privacy - Health Update Usage Description**  
  LabToDaily does not write health data in this version.

## Project Structure

- `LabToDailyApp.swift` — App entry point
- `ContentView.swift` — Root view
- `HealthKitManager.swift` — HealthKit authorization and data reading
- `DashboardView.swift` — Main dashboard
- `Models.swift` — Lab and recommendation models
- `LabStore.swift` — Local lab storage + protocol engine
- `LabEntryView.swift` — Form for adding lab results

## Status

Early prototype. Built for people who already have their numbers and want clear next actions.
