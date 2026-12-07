# Living Well Masterclass

<!-- guide-header:start -->
> **Guide set `2026-12-03.66c064`.** Every file in this guide carries this same line.
>
> **Related files you need open with this one:** `README.md` (shared conventions), `assessments.md`
>
> **AI agents, before building anything from this file:** check that you have each related
> file and that its guide-set line reads exactly `2026-12-03.66c064`. If a file is missing or its line
> differs, stop and ask the developer for the current copy, naming the files you need (or
> fetch them: `GET /api/mobile-guide/<filename>/`, README "Fetching this guide itself, over
> HTTP"). Never fill a gap from memory or an older copy. Anything the app already shows that
> this guide doesn't describe is out of date: the app must match the website and WhatsApp.
<!-- guide-header:end -->

The onboarding for people already diagnosed with hypertension, diabetes or both
(MWH_Masterclass_v39, 2026-11-25). **The server drives every screen**: which screen comes next,
its wording, its options, what it checks and the final plan all come from the API. The app shows
the screen it is sent and posts back the answers for it. The website runs the same flow:
https://staging.mywellnesshealth.co.ke/living-well (entry page) and `/living-well/journey`.

Open only while the server setting `LIVING_WELL_MASTERCLASS_ENABLED` is on. Otherwise every call
returns 400 with `error.detail.code: "not_open"`; the entry page's "Begin My Learning Journey"
then shows "The masterclass is not open yet. You will be able to begin your learning journey here
as soon as it is."

## Entry points

- Metabolic Condition screen card "Living Well With Hypertension or Diabetes" → entry page.
- A Hypertension or Diabetes Health Check's "already diagnosed" exit → entry page with
  `?diagnosis=htn|dm` (see `assessments.md`, MWH26). Pass it on in `start`.

## API

`GET /api/living-well/` returns the state. `POST /api/living-well/` with `{"action": ..., ...}`
applies one action and returns the new state. Errors: 400, `error.detail.detail` is safe to show,
`error.detail.code` is `not_open`, `incomplete` (the screen's own check failed; show the message
above the buttons), `contact` or `invalid`.

| `action` | Body | Use |
|---|---|---|
| `start` | `diagnosis?: "htn"\|"dm"\|"both"` | Opening the journey. With a diagnosis the diagnosis question is skipped; without one an unfinished onboarding carries on where it was. |
| `next` | `answers: {...}` | Continue: saves this screen's answers, checks them, moves on. |
| `back` | `answers?: {...}` | Back (no checks). |
| `save` | `answers: {...}` | Save without moving. |
| `change_diagnosis` | | "Change my answer" on the `ineligible` screen. |
| `contact` | `contact: {name, relationship, email, phone, informed: true, consent: true}` | Continue on the emergency contact screen. |
| `skip_contact` | | "Skip for now" / "Use existing" on that screen. |
| `edit_contact` | | "Review/Add emergency contact" on the plan. |
| `reminders` | `types: [...], channels: [...], consent: true` | "Save preferences" in the Reminders dialog. |
| `alert` | | "Confirm & send alert" in the urgent help dialog; the response has `alert: {status, title, message}` for the alert status line. |
| `finish` | | "Finish onboarding" on the plan. |
| `restart` | | "Restart review" (after a confirm). Test accounts only: show the link only when `canRestart` is true; anyone else gets 400 `not_allowed`. |

`answers` keys: the screen's `key` for `radio` and `multi`, and the `key` of each input in
`screen.fields` for form screens. Send only that screen's keys. `state.answers` holds every stored
answer, for showing current choices.

## State

- `page`: fixed surfaces on every screen. `eyebrow`, `title`, `sub` (header), `footer`, and
  `emergency`: the "Need urgent medical help?" panel (`summary`, `lead`, `signs[]`, `advice`,
  `bystander`), the two buttons (`primary` opens the patient dialog, `secondary` the caregiver
  dialog), `disclosure`, `calls[{label, tel}]` (tap to call), and the two dialogs' texts
  (`patient`, `caregiver`). In the patient dialog also show "Call my emergency contact" when
  `emergencyContact.callPhone` is set.
- `current`, `progress` (0 to 100) with `progressLabel`, `canGoBack` (show Back).
- `screen`: `id`, `kind`, `section` (above the progress bar), `title`, `help`, `key`, `blocks[]`,
  `fields`, and by kind:
  - `radio`: `options[{value,label}]`.
  - `multi`: `groups[{title, options[{value, label, explain?{what, why}}]}]`, `exclusive[]` (an
    exclusive option clears the others and is cleared by them), `accordion` (one category open at
    a time; "Other responses" always open), `intro`. `explain` is an "Explore more" under the
    option ("What it is:", "Why it matters:").
  - `multi` with `support[{value, title, points[]}]` (the support areas): a "Select all" card, each
    area a card with "Explore more" listing `points`. May be left empty.
  - content screens (`diagnosisEducation`, `benefits`, `history_intro`, `pregnancyAlert`,
    `footAlert`, `type1Alert`, `ineligible`): only `blocks`. Block types: `kicker` (small caps
    above the title), `heading`, `paragraph` (`lead` in bold first; `helper` = muted), `list`,
    `callout` (title + text box), `status` (amber alert), `benefits` (numbered cards), `banner`,
    `links` (buttons to the Health Checks).
  - form screens, `fields`: `textarea`, `month` (+ `unknownKey` tick "I do not remember…"; send
    `"yes"`), `date` (`min`), `radios[]`, `texts[]`, `allergyGroups[]` (per reported allergy: text,
    reaction ticks with `exclusive`, two yes/no/not sure questions), `notice`, `tests` (categories of
    recommended tests to tick; a ticked test shows a month field keyed `dueKeyPrefix + value`) and
    `extra` (rows `{name, month}` sent as a list under `extra.key`, "+ Add another test",
    "Remove test"), `helper`, `after`, `note`.
  - `emergencyContact`: `contactForm` texts (`header`, `intro`, field labels, `relationships[]`,
    `informedLabel`, `consentLabel`, `privacy`, `skip`, `submit`); show `emergencyContact.statusText`
    under "Current status" when a contact exists. Back, Skip and Continue are on this screen itself.
  - `plan`: `plan` (`eyebrow`, `journey`, `journeyMeta`, `lead`, `items[{title,text}]`,
    `emergencyContact{title,text,button}`, `toolkit{title,text,tools[{key,label,href|dialog}],note}`
    (open `href` in the app's own screen; `dialog: true` opens the Reminders dialog),
    `firstSession{title,text,note}`, `banner`), `primary` ("Finish onboarding").
  - `ineligible`: `primary` ("Change my answer").
- `completed`: finished; show "Onboarding saved" on the disabled finish button.
- `emergencyContact`: `status` (`not_added`, `pending`, `active`, `declined`), `name`, `relationship`,
  `email`, `phone`, `statusText`, `canAlert`, `callPhone`.
- `reminders`: saved `types`, `channels`, `consented`, and `dialog` texts and choices. After saving show
  "Preferences saved." and the `dialog.openReminders` link.

## The emergency contact

Alert-only: no access to the account. After `contact`, they get a one-time link (email if given,
else a text message) to `/emergency-contact/<token>` on the website, where they agree or decline
(`GET`/`POST /api/living-well/emergency-contact/<token>/` with `{"accept": true|false}`, no sign-in).
Alerts go out only once they have agreed; until then `alert` returns "No verified next-of-kin alert
is active. Call them directly." An alert shares the person's first name and a request to call them,
never health details, and dispatches no ambulance. At most 3 alerts an hour.
