# Workplace Wellbeing (Sessions 1 to 4): API contract

<!-- guide-header:start -->
> **Guide set `2026-12-03.66c064`.** Every file in this guide carries this same line.
>
> **Related files you need open with this one:** `README.md` (shared conventions)
>
> **AI agents, before building anything from this file:** check that you have each related
> file and that its guide-set line reads exactly `2026-12-03.66c064`. If a file is missing or its line
> differs, stop and ask the developer for the current copy, naming the files you need (or
> fetch them: `GET /api/mobile-guide/<filename>/`, README "Fetching this guide itself, over
> HTTP"). Never fill a gap from memory or an older copy. Anything the app already shows that
> this guide doesn't describe is out of date: the app must match the website and WhatsApp.
<!-- guide-header:end -->

How the website does it: https://staging.mywellnesshealth.co.ke/assessments/corporate-wellbeing

The backend decides everything: which questions apply, validation, safety handling, when a
session unlocks, and the findings. The app draws what the API returns and sends the
employee's answers. All wording comes from the API (`bank.items` for questions, `bank.screens`
for every other screen); never type wording into the app.

Display rules: never show question numbers ("Q3", "S3-Q8"), question counts ("10 of 14",
"14 core questions") or dashes. The API's text has none, so showing it as given is enough.

## Hub

`GET /api/assessments/workplace-wellbeing/hub/`

```json
{
  "access": true,
  "gap_hours": 168,
  "session1": {
    "chosen_slug": "phq9",
    "session_id": "uuid",
    "status": "completed",
    "completed_at": "2026-11-18T09:00:00Z",
    "choices": [{"slug": "phq9", "title": "Depression check (PHQ-9)"}, {"slug": "gad7", "title": "Anxiety check (GAD-7)"}, {"slug": "stress", "title": "Stress check (PSS-4)"}]
  },
  "sessions": [
    {"slug": "workplace-wellbeing-2", "number": 2, "title": "Workload and Work Design", "status": null,
     "completed_at": null, "session_id": null, "allowed": true, "next_eligible_at": "2026-11-25T09:00:00Z",
     "blocked_reason": null, "prior_title": "Session 1"}
  ],
  "workplace_context": {"completed": true, "updated_at": "2026-11-26T10:00:00Z"}
}
```

- `access: false`: Workplace Wellbeing isn't unlocked on the account; show no sessions.
- `session1.can_change: true`: the chosen check hasn't been started (no answer yet), so offer
  the other two checks; choosing one calls the Session 1 endpoint below with that slug. Once
  the employee answers the first question it becomes `false`.
- `can_retake: true` (test accounts only, `TEST_USER_EMAILS`): sessions are never locked and a
  finished one can be retaken (see Retakes). For a test account `session1.can_change` stays
  `true` after Session 1 is finished, so it can be retaken with any of the three checks.
- A card with `allowed: false` is locked. Show "Opens {next_eligible_at in Nairobi time}" or,
  when `next_eligible_at` is null, "Opens seven days after you finish {prior_title}".
- `status` is the latest session's status (`null` = never started, `completed` = show findings).

## Session 1 choice

`POST /api/assessments/workplace-wellbeing/session-1/` with `{"slug": "phq9" | "gad7" | "stress"}`.
Returns `{"session_id", "slug", "status"}`; then open that check as usual. One check counts as
Session 1. A different slug replaces the choice while it is unstarted (the unused session the
programme opened is removed). Errors (`400`, `detail` + `code`): `access_required`,
`already_chosen` (the chosen check has been started), `assessment_in_progress` (with
`blocking_slug`).

## Workplace Context profile

`GET /api/assessments/workplace-wellbeing/context/` returns
`{"version", "completed", "answers", "updated_at", "bank"}` (`bank` as in the session bank's
`workplace_context` below). `PUT` the same path with `{"context": {...}}` to update it. Only the
employee ever sees it.

## A session (Sessions 2, 3, 4)

Create the session as usual (`POST /api/assessments/{slug}/session/`), then:

`GET /api/assessments/{slug}/session/{id}/workplace-wellbeing/` returns the state:

| Field | Meaning |
|---|---|
| `bank.screens` | Every other screen's wording: `intro` (eyebrow, title, lead, stats, notice, start, start_after_context, update_context), `context` (Session 2 Part A labels), `form_footer`, `help_button`, `top_buttons` (Session 3: Get help now, Support options), `safety_notice`, `safety_unsure`, `sensitive_note` + `sensitive_ids` (shown under those questions), `emergency`, `professional`, `paused`, `support`, `private_support`, `evidence`, `help` (Session 4, with `titles`/`leads` keyed `danger`/`unsure`/`urgent`/`default`), `results`, `messages` (`required`, `safety_required`, `max` with `{n}`), `back`, `continue`, `finish`. Session 2's `workplace_context.text` holds the Part A and hub-editor wording and messages. Optional strings (for example `paused.lead`, `paused.notice`, `paused.note`, `help.preview_note`) may be absent: draw only what is sent, never a blank line. |
| `bank` | Every question: `id`, `stage`, `title`, `type` (`single`/`multi`/`text`), `options` (`value`, `label`, `guidance`), `max`, `exclusive`, `optional`, `help`, `extras` (separate answer buttons: `label`, `value`, `note`), `none_control` (Session 2 q6 only), `placeholder`, `max_length`. Session 2 also has `workplace_context`. Show `label`; send `value`. |
| `answers` | Saved answers. Single = string, multi = list of strings, text = string. |
| `context`, `context_complete` | Session 2 only: the Workplace Context answers. |
| `position` | Where the employee was, as last saved (`screen`, `index`, `wc_index`, `safety_return`). |
| `paused_at` | Set while the session is paused at a safety exit. |
| `safety_signals` | Server-detected: `immediate_danger`, `safety_unsure`, `urgent_support`. |
| `interim` | Session 3 while in progress: the ordinary findings so far, for the safety exit's personal summary. |
| `result` | When completed: `report` (`title`, `lead`, `sections[]` with `title`, `tone`, `items[]`, `bullets`, `paragraphs`, `empty`, `note`), `share_text`, `private` (Session 3 on-screen panels), `work_context` (Session 2, on screen only). |

`POST` the same path with `{"action", "snapshot": {"answers", "context", "position"}}`:

| Action | Effect |
|---|---|
| `save` | Stores the answers and position. Hidden answers are dropped. |
| `save_context` | Session 2: validates the Workplace Context and saves it to the profile. |
| `finish` | Completes the session. Errors: `context_incomplete`, `missing:{question_id}`, `safety_active` (Session 3 with immediate danger). |
| `pause` | Pauses at a safety exit (never completes). |
| `resume` | Ends the pause. Session 3 asks the safety question again; Session 4 asks the immediate-safety question again if it was "Yes". |

A completed session can't be changed (`code: completed`). A paused session rejects `save`
(`code: paused`).

**Safety screens.** Session 3: when `safety` is "Yes", show the emergency screen at once
(999, 112, and 1195 for gender-based violence; calls are the employee's own action). Session 4:
when `q11` is "I feel I need support urgently" or `q11a` is "Yes" or "Unsure", show the help
screen at once. A "Get help" control must be reachable on every Session 3 and 4 screen.

**Retakes (test accounts only).** When the hub says `can_retake`, a finished session shows
"Retake this assessment": `POST /api/assessments/{slug}/session/` with `{"retake": true}`
returns a fresh session; open it as usual. Real employees never see this.

**Report.** `POST .../report/` (PDF) and `.../report/email/` work as for other assessments
(Download, Email, Share, as everywhere else).
They are available when the session is completed, or when Session 3 is paused at its safety
exit. They never contain sensitive answers, private comments or support choices.

## Employer report (organisation admin only)

`GET /api/assessments/workplace-wellbeing/employer/{invite_code_id}/{slug}/` for the package
owner. `?export=csv` returns the same released figures as CSV. The response has `released`,
`cohort`, `page` (all the session's wording and layout: draw it as given), `questions[]`
(withheld ones carry only `withheld_reason`), `review_topics`, `shown`, `withheld`, `total`.
Nothing in it identifies an employee.
