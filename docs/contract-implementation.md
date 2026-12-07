# Contract implementation tracker

This file maps the mobile contract guide set to Flutter implementation files,
tests, and commits. Update the relevant row in the same commit as every
contract-driven feature change.

Guide set: `2026-12-03.66c064`

Status meanings:

- `Implemented`: the documented mobile flow is present and covered by tests.
- `Partial`: some documented behavior exists, but the row lists open work.
- `Missing`: no production implementation exists yet.
- `Removed`: an obsolete implementation was deleted because the contract no
  longer describes it.

| Contract | Status | Flutter entry points | Contract tests | Remaining work |
| --- | --- | --- | --- | --- |
| `README.md` shared UI rules | Partial | `lib/common/res/app_typography.dart`, `lib/common/widgets/` | Flutter analyzer and widget suite | Finish replacing feature-level direct font declarations. Localization tests check resource coverage and prevent raw keys in the app. Native stacked-route back buttons are intentionally retained for platform behavior. |
| `README.md` shared API rules | Partial | `lib/core/api_client/`, `lib/main.dart` | `test/features/auth/auth_api_contract_test.dart` | Protected reads retry once after a shared token rotation. Writes require an explicit retry. Invalid refresh clears the session. Acting headers and acting-session expiry are pending. |
| `auth-and-signup.md` | Partial | `lib/features/auth/`, `lib/features/geography/` | `test/features/auth/` | Align signup steps and copy, international identity, reset delivery selection, verification destinations, and SHR status handling. |
| `account-and-profile.md` | Partial | `lib/features/account/` | `test/features/account/` | Native sections share the raw profile load. Contact verification, Security, Privacy, export, and device notification settings have entry points. Account copy and fallback errors are localized in English and Kiswahili. Finish acting restrictions and verify staging parity. |
| `annual-wellness-plan.md` | Missing | — | — | Add API models, state, plan screen, actions, and tests. |
| `assessments.md` | Partial | `lib/features/assessments/`, `lib/features/home/presentation/widgets/assessment_progress_card.dart` | `test/features/assessments/`, `test/features/home/` | Generic sessions support payment polling, blocking-session recovery, retakes, navigator alerts, read-only referral lookup and report export. Remaining work includes catalogue ordering, category access and checkout, hubs, dependent/assisted entry, workplace chapters, specialized assessment engines, result and booking parity, and complete health-check follow-up cards. |
| `living-well-masterclass.md` | Missing | — | — | Implement the server-driven onboarding and plan. |
| `reference-workplace-wellbeing.md` | Missing | Generic assessment renderer only | — | Add the workplace context, chapter state, and saved-session flow. |
| `reference-sexual-health-v15.md` | Missing | Generic assessment renderer only | — | Add the V15 state machine, result behavior, follow-up, and anonymous partner notification. |
| `vitals-medications-appointments.md` | Partial | `lib/features/vitals/`, `lib/features/medications/`, `lib/features/appointments/` | `test/features/vitals/`, `test/features/appointments/` | Monitoring access redirects locked members before showing logging and preserves demo-restricted reading history. Still needed: the multi-record Period & Pain Tracker, legacy BP state replacement, blood-sugar decision flow, insulin/supply/refill/injection features, and appointment edit/reminder behavior. |
| `bookings-and-consultations.md` | Partial | `lib/features/bookings/`, `lib/features/appointments/` | `test/features/appointments/` | Add the four-step facility flow, booking detail/timeline, consent, summaries, downloads, email, and post-visit follow-up. |
| `payments-and-packages.md` | Partial | `lib/features/pricing/` | — | Add module-specific access, card/bank/manual payments, status polling, proof submission, donations/subsidies, and Billing pages. |
| `health-records-and-shr.md` | Partial | `lib/features/health_profile/`, `lib/features/auth/presentation/pages/shr_consent_screen.dart` | `test/features/health_profile/` | Native medical history and DHA polling are route-scoped. Finish remaining SHR states and confirm staging parity for visit follow-up and visit checklists. |
| `next-of-kin.md` | Partial | `lib/features/account/presentation/widgets/next_of_kin_panel.dart` | — | The account holder can manage invitations and access. Add invitation acceptance, acting context, banner, routing, and tests. |
| `push-notifications.md` | Partial | `lib/features/notifications/` | `test/features/notifications/` | Taps use documented `data.url` links or default to Dashboard. Documented destinations use the regular-user website until their native screens are ready. Native Billing, Booking Detail, Visit Follow-Up, and assessment follow-up destinations are still needed. |

## Change log

| Commit | Contract work |
| --- | --- |
| `95f47f7` | Saved guide set and the dashboard health-check parsing/profile-filter baseline. |
| `08b0373` | Began shared Poppins and flat-focus alignment. |
| `1b6d89d` | Saves the December guide set and native account and medical-history work. |
| `47bea8b` | Restores native platform back navigation, removes unused placeholder features, introduces this tracker, and replaces the Health Profile web-style rendering with structured localized tabs. |

## Pull-request checklist

- Link every changed contract row.
- Add or update the corresponding contract test.
- Add every new user-facing message to all supported locale files.
- Do not introduce literal user-facing text in Dart widgets, dialogs, snackbars,
  semantics, tooltips, or validation messages.
- Regenerate routes and serialization code when annotated sources change.
