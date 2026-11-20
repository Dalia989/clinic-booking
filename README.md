# Al Noor Family Clinic: appointment booking

A cross platform appointment booking application for a family clinic, built with
Flutter and Dart. Patients register and sign in, reception books a visit and
prices it, and clinic staff can list, change or remove a stored appointment.

Mobile Application Development (COMP 30040.2), Coursework 2 mini project,
Fall 2026. Middle East College, Department of Computing.

---

## What it does

| Screen | What it carries |
| --- | --- |
| Login | Email and password, validated before any request is sent |
| Register | Name, email, mobile, password and confirmation, each with its own rule |
| Home | Routes by role: clinic staff also see record management |
| Transaction | The booking form, plus Calculate, INSERT, Reset, REPORT VIEW and Close |
| Report view | Every stored appointment, with the count and the total billed |
| Admin | The record list and DELETE |
| Record | Opens with every field locked; UPDATE edits through a separate box |

Appointments are stored in **Cloud Firestore**, and sign in uses **Firebase
Authentication**. Who may write what is decided by the security rules in
`firestore.rules`, not by hiding buttons.

## Running it on a machine that has never seen this project

### 1. Install the toolchain

| Tool | Version used here |
| --- | --- |
| Flutter SDK | 3.44.2 stable (Dart 3.12.2) |
| Android SDK | platform 34 or newer, with build tools |
| JDK | 17 |

Gradle installs itself from the wrapper, so nothing else is needed for Android.
Check the setup with:

```bash
flutter doctor
```

### 2. Fetch the packages

```bash
cd clinic_booking
flutter pub get
```

### 3. Choose where the data goes

The application decides this once, at startup, and prints the live store at the
bottom of the screen so a demonstration is never ambiguous.

**Option A, the local emulator.** No cloud account, no network, nothing leaves
the machine. This is how the project was developed and tested.

```bash
# install the Firebase CLI once
npm install -g firebase-tools

# terminal one: start Firestore and Authentication locally
firebase emulators:start --only auth,firestore --project demo-clinic-booking

# terminal two: run against them
flutter run --dart-define=USE_EMULATOR=true --dart-define=EMULATOR_HOST=10.0.2.2
```

`10.0.2.2` is how an Android emulator reaches the host machine. On a physical
handset use the host's IP address on the same network; in a browser use
`localhost`.

**Option B, a real Firebase project.**

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure          # rewrites lib/firebase_options.dart
firebase deploy --only firestore:rules
flutter run                    # no --dart-define, so it uses the project
```

Enable the **Email/Password** provider in the Firebase console first, or sign in
fails with `operation-not-allowed`.

> `lib/firebase_options.dart` as committed points at `demo-clinic-booking`, a
> project id the emulator reserves for offline work. It holds no real key, and
> none should ever be committed.

### 4. Staff accounts

An account on the clinic domain is treated as staff and sees record management:

```
reception@alnoorclinic.om
```

Anything else is a patient account. This is a deliberate simplification and the
first item in the recommendations: the role belongs in a custom claim, with the
security rules reading that instead of a string pattern.

## Tests

```bash
flutter analyze lib          # must be clean
flutter test                 # 66 unit and widget cases
```

The end to end run drives the application on a device, writes to Firestore and
captures the interface figures into `screenshots/`:

```bash
firebase emulators:start --only auth,firestore --project demo-clinic-booking

flutter drive --driver=test_driver/integration_test.dart \
              --target=integration_test/app_flow_test.dart \
              -d <device-id> \
              --dart-define=USE_EMULATOR=true \
              --dart-define=EMULATOR_HOST=10.0.2.2
```

## Building

```bash
flutter build apk --release     # android, single APK
flutter build web --release     # browser build
```

The release build is signed with the debug key, which is enough to install and
demonstrate. A store submission would need a keystore and a signing config, and
that is listed as remaining work.

## How the code is arranged

```
lib/
├── core/        clinic details, colour scheme, shared header, close action
├── domain/      the fee rule, the field rules, the appointment record
├── data/        the repository contract and its two implementations,
│                plus the sign in service
└── features/    one folder per screen area
```

Nothing in `features/` imports Firestore. The screens depend on
`AppointmentRepository`, an abstract class with four operations, and two classes
satisfy it: the Cloud Firestore one the application runs on, and an in memory
one the widget tests use. That is why the tests need no network, no emulator and
no Firebase project.

## Known limitations

- The staff role is read from the email domain rather than from a custom claim.
- The report view shows every appointment to any signed in account, which
  matches the brief but is not what a clinic should do with patient data.
- There is no offline queue: a booking cannot be taken without a connection.
- Performance has not been measured against the frame budget.
