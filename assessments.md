# Assessments

<!-- guide-header:start -->
> **Guide set `2026-12-03.66c064`.** Every file in this guide carries this same line.
>
> **Related files you need open with this one:** `README.md` (shared conventions), `account-and-profile.md`, `annual-wellness-plan.md`, `bookings-and-consultations.md`, `payments-and-packages.md`, `push-notifications.md`, `reference-sexual-health-v15.md`, `reference-workplace-wellbeing.md`, `vitals-medications-appointments.md`
>
> **AI agents, before building anything from this file:** check that you have each related
> file and that its guide-set line reads exactly `2026-12-03.66c064`. If a file is missing or its line
> differs, stop and ask the developer for the current copy, naming the files you need (or
> fetch them: `GET /api/mobile-guide/<filename>/`, README "Fetching this guide itself, over
> HTTP"). Never fill a gap from memory or an older copy. Anything the app already shows that
> this guide doesn't describe is out of date: the app must match the website and WhatsApp.
<!-- guide-header:end -->

> **Before building anything from this file, check it against the web
> platform** — the user web app, live on staging at https://staging.mywellnesshealth.co.ke/ (the source of truth).
> The mobile app implements exactly the regular-user features that exist
> and are usable there, with the same screens, labels and wording, and
> nothing more: no doctor, admin or organization-buyer features, no
> hidden UI, no mobile-only extras, and a feature behind one of web's
> build switches only behind the same switch. If something
> here doesn't match the web platform, or you think a feature is missing,
> don't build it — confirm with the product owner first.

Covers: how the web app surfaces each assessment, catalog browsing,
session lifecycle (including the one-assessment-at-a-time rule), the
question-answer loop, payment gating/auto-unlock, completion and the
result screens, PDF reports, the dashboard's "My Health Checks &
Follow-Up", and the Cancer journeys. See the [README](./README.md) for the
shared envelope (auth, error shape, base URL) this file assumes.

Everything below is what the web app calls and shows.

## The assessments the web app offers

Web surfaces 20 assessment slugs, each from a specific entry point. Labels
below are the exact text the web UI shows (sidebar,
dashboard cards, hub titles).

| Web entry point (sidebar / dashboard) | Where it lands | Slugs (backend `category`) |
|---|---|---|
| Sidebar "Assessments & Screenings" → **"Cancer Awareness & Screening"**; dashboard card **"Cancer Awareness"** (hidden once `profile.cancer_diagnosed` is true) | The **Cancer hub** `/assessments/cancer` ("Cancer Awareness & Screening"), for everyone, paid or not (see "Hub and Learn More screens" below): a "Learn More About Cancer" card, then one card per check ("Breast Cancer", "Cervical Cancer", "Oesophageal Cancer", "Colorectal Cancer", "Prostate Cancer") whose "Start health check" opens the check when Cancer is unlocked, or the Cancer package when it isn't. The **"Cancer"** card on the unfiltered `/assessments` page opens the hub too | `breast-cancer`, `cervical-cancer`, `esophageal-cancer`, `colorectal-cancer`, `prostate-cancer` (`Cancer`) |
| Sidebar → **"Hypertension & Diabetes"**; dashboard card **"Metabolic Health"** | `/assessments?category=Metabolic`, headed "Metabolic Condition" | `hypertension`, `diabetes` (`Metabolic`) |
| Sidebar → **"Mental Health & Wellness"**; dashboard card **"Mental Wellbeing"** | `/assessments?category=Mental health`, headed "Mental Wellbeing" | `phq9`, `gad7`, `stress` (`Mental health`) |
| Sidebar → **"Women's Health"**; dashboard card **"Women's Health"** | The Women's Health hub `/assessments/women-health` (see "Hub and Learn More screens" below) → "Endometriosis Health Check" card → the Endometriosis help screen: **"For myself"** or **"For a young loved one"** | `endometriosis`; `endometriosis-dependent` for "For a young loved one" (`Reproductive health`) |
| Sidebar top-level **"Sexual & Urinary Health"**; dashboard card **"Sexual Health"** | `/assessments?category=Sexual & urinary`, headed "Sexual & urinary health" | `sti-uti`, which uses its own flow (see "Sexual & Urinary Health Check V15" below). `sti-uti-followup` is the day-7 check-in, reached only from its invitation. A Sexual & urinary package purchase lands on `/assessments/sti-uti` |
| Sidebar top-level **"Ebola"** (red); dashboard **"Ebola"** card under "Public Health Information" | **Paused until further notice.** Both go straight to Learn More About Ebola, `/assessments/ebola-screening/learn-more` (see "Hub and Learn More screens" below). There is no hub, no start button, no pathway picker and no questionnaire; web redirects every other Ebola page to Learn More, except an existing result | `ebola-screening`, `ebola-screening-assisted` (paused); `ebola-screening-child` (retired for good, even if Ebola is unpaused) (`Public health screening`) |
| Dashboard card **"Workplace Wellbeing check-in"**; a **"Corporate Workplace Wellbeing"** card at the bottom of the Mental Wellbeing list | `/assessments/corporate-wellbeing`: the Workplace Wellbeing hub (§2.4) | Session 1 is `phq9`, `gad7` or `stress`; then `workplace-wellbeing-2`, `-3`, `-4` (`Workplace wellbeing`) |

`endometriosis-dependent`, `ebola-screening-assisted` and
`ebola-screening-child` are `hidden_from_catalog=True`: they never appear in
`GET /api/assessments/` and are only reached through the pickers above
(§2.3). While Ebola is paused only the Endometriosis picker is reachable.

**What this person sees.** Use `GET /api/assessments/for-me/` for every list, card and hub.
Fetch it fresh, since it changes when access is bought or the profile changes:

```json
{
  "assessments": [{ "slug": "phq9", "category": "Mental health", "title": "...", "short_title": "...",
                    "tagline": "...", "excluded_gender": null, "dependant_variant_slug": null,
                    "package_id": "mental_health", "service_id": "mental", "visible": true,
                    "available_for_self": true, "unlocked": false }],
  "categories": [{ "key": "Mental health", "visible": true, "unlocked": false,
                   "entry": "package", "service_id": "mental" }],
  "workplace_wellbeing": { "visible": true, "unlocked": false, "price_kes": 200 },
  "has_packages_to_buy": true,
  "owned_package_ids": [],
  "adults_only": false
}
```

Show only assessments and categories with `visible: true`. `available_for_self: false`
means the person can only complete it for a dependant. These two fields already account for
the person's gender and age: never compare `excluded_gender` with the profile yourself.

`adults_only: true` means the account is under 18. The dashboard then hides the **"VIEW OUR
PACKAGES"** card, and the assessments page (https://staging.mywellnesshealth.co.ke/assessments)
shows only **"Assessments are for adults"**, "My Wellness Health assessments are for adults
aged 18 and over. A parent or guardian can complete the Endometriosis Health Check for a young
person from their own account." and a "Back to dashboard" link.

| Category `entry` | Open |
|---|---|
| `list` | The category's assessments, or its hub |
| `package` | That category's package, `/wellness-packages?service=<service_id>` |
| `guidance` | The free guidance for someone with a diagnosis (§8). Hide this category's dashboard tile |
| `hub` | The category's own landing page: the Cancer hub `/assessments/cancer` for `Cancer` (open to everyone; its checks still need the category's `unlocked`), and Learn More About Ebola for `Public health screening` while Ebola is paused |

Show a spinner until this has loaded, so a locked list never flashes.

Ebola has no package of its own. While it is paused, `can-start` returns
`assessment_paused` for every Ebola slug before any other check, so
`ebola_access_required` never comes back, and the Learn More page shows no
start button, no "Health check locked" card and never opens the picker,
even from a `?view=entry` link.

**Workplace Wellbeing** (paused on the packages screens since 2026-10-30,
but still reachable as below). Both Workplace cards show when
`workplace_wellbeing.visible` is true. When `unlocked` is false they add "KES {price_kes} to
unlock." and the button reads "View". When it's true the button reads "Continue". The two
cards differ when access is missing:

- **Dashboard card:** always opens the hub `/assessments/corporate-wellbeing`.
  The hub has no access gate. Chapter 1's own intro page then shows the
  normal "Assessment Locked" card (§2.2), which sells the
  `workplace_wellbeing` category package (see
  [`payments-and-packages.md`](./payments-and-packages.md)).
- **Mental Wellbeing list card:** goes to
  `/wellness-packages?service=workplace`. The packages page ignores a
  hidden service in that link, so the user just lands on the packages
  home screen with no Workplace option.

**Catalog screens.** On the Endometriosis help tab, the `endometriosis` entry's
`available_for_self: false` shows a note instead of the "For myself" option.

- The unfiltered `/assessments` page, "Health Assessments & Risk
  Screenings", shows four category cards in this order: "Cancer",
  "Women's Health", "Mental Wellbeing", "Metabolic Condition". Subtitles:
  "Cancer risks and screening", "Endometriosis and periods", "Mood,
  anxiety and stress", "Blood pressure and diabetes". Each has an
  "Explore" link. A category with `visible: false` is
  dropped. Sexual & urinary, Public health screening and Workplace
  wellbeing are left out (they have their own entry points above). Above
  the grid, a **"View plans & pricing"** card ("Unlock every assessment in
  a category with one package, or pay for a single assessment as you go.",
  "See packages" → `/packages`) shows when `has_packages_to_buy` is true.
- The dashboard's **"Explore Health Checks"** grid (2026-11-03 design)
  has five tiles, in this order, with their own wording: **"Cancer
  Awareness"** ("Know your risks and screening needs"), **"Metabolic
  Health"** ("Hypertension and diabetes assessments"), **"Mental
  Wellbeing"** ("Stress, anxiety and mood"), **"Women's Health"**
  ("Endometriosis, periods and pain") and **"Sexual Health"** ("Private
  and confidential care navigation"), each with "Explore ↗". Same catalog
  filters as above; a tile shows only when its category has an assessment
  left after filtering, and Cancer Awareness is hidden once
  `profile.cancer_diagnosed` is true. Cancer goes to the Cancer hub
  `/assessments/cancer` (paid or not), Women's Health to its hub, the
  rest to `/assessments?category=…`; any other category whose `entry` is
  `package` goes straight to `/wellness-packages?service=<service_id>`.
  The **"Cancer"** card on the unfiltered `/assessments` page also opens
  the Cancer hub.

**Category list layout** (`/assessments?category=…`). A header with a back
button (→ `/assessments`), "My Wellness Health" and the category name.

Cancer never shows this list: `/assessments?category=Cancer` always
redirects to the Cancer hub (below), so the Cancer card lines are only used
there.

- **Mental health, Metabolic and Sexual & urinary** use a hero plus one
  card per assessment. Each card shows `short_title` (or the fixed title
  below), a fixed one-line description (falling back to `tagline`) and
  "Start health check". A fixed disclaimer sits under the list.

  | Category | Hero heading | Hero text | Disclaimer |
  |---|---|---|---|
  | Mental health | "Check in with your mind." | "Understand your emotional wellbeing with confidential checks for mood, anxiety and stress." | "Health checks provide educational guidance and care navigation. They do not diagnose a mental health condition or replace a clinical consultation." |
  | Metabolic | "Stay ahead of pressure and sugar." | "Understand your blood pressure and blood sugar health, and know when to seek care." | "Health checks provide educational guidance and care navigation. They do not diagnose hypertension or diabetes, or replace clinical measurement and consultation." |
  | Sexual & urinary | "Private. Confidential. Professional." | "Understand your symptoms, identify potential health concerns, and receive guidance on the appropriate next steps." | "Health checks provide educational guidance and care navigation. They do not diagnose an infection or replace clinical testing and consultation." |

  The card descriptions (the Cancer lines are reused on the Cancer hub):

  | Slug | Description |
  |---|---|
  | `breast-cancer` | "Review symptoms, family history, lifestyle factors and screening options." |
  | `cervical-cancer` | "Check HPV and screening history, reproductive health factors and warning signs." |
  | `esophageal-cancer` | "Understand swallowing symptoms, lifestyle risks and when to seek care." |
  | `colorectal-cancer` | "Review bowel symptoms, family history and screening guidance." |
  | `prostate-cancer` | (none, so it uses `tagline`) |
  | `phq9` | "Understand how you've been feeling emotionally over the last 2 weeks." |
  | `gad7` | "Explore feelings of anxiety and worry over the last 2 weeks." |
  | `stress` | "Reflect on how stressful the past month has felt." |
  | `hypertension` | "Review your blood pressure history, lifestyle, family history and warning signs." |
  | `diabetes` | "Review your blood sugar history, lifestyle, family history and warning signs." |

  The Mental Wellbeing list ends with the "Corporate Workplace Wellbeing"
  card ("A confidential three-session check-in on your work and
  wellbeing.", "3 sessions"), when eligible (above).

  The Metabolic Condition list ends with a **"Living Well With Hypertension or Diabetes"**
  card for everyone (no payment gate): "Already diagnosed? Join our masterclass to understand
  your treatment, improve daily care and reduce your risk of complications.", link
  "Explore masterclass", opening the Living Well entry page
  (https://staging.mywellnesshealth.co.ke/living-well). That page is static: its "Begin My
  Learning Journey" button shows "The masterclass is not open yet. You will be able to begin
  your learning journey here as soon as it is." until the masterclass is built.

  The `sti-uti` card's title is "One Health Check. Multiple Care
  Pathways." and its description "Check for symptoms and concerns related
  to:", followed by five bullets: "Sexually transmitted infections (STIs)",
  "Urinary tract infections (UTIs)", "Candidiasis (yeast infections)",
  "Possible kidney infections", "Recent HIV exposure and the need for PEP".
  Leave out the "Candidiasis (yeast infections)" bullet when the user's
  `gender` from `GET /health-profile/` is `"male"`.
  Under the Sexual & urinary list, above the disclaimer, a note reads
  "**Possible recent HIV exposure?** Seek a healthcare professional
  immediately for PEP assessment. Do not wait to complete this health
  check. PEP must be started within 72 hours when indicated." See
  https://staging.mywellnesshealth.co.ke/assessments?category=Sexual%20%26%20urinary.

Every card opens `/assessments/<slug>`, the intro (§2.2).

### Hub and Learn More screens

- **Women's Health hub** (`/assessments/women-health`), titled "Women's
  Health". Hero: "Understand your body better." / "Explore your
  reproductive health and keep track of symptoms that matter." Three
  cards:
  - "Learn More About Endometriosis" ("Learn more") → the Learn More page.
  - "Endometriosis Health Check" ("Start health check") → the Learn More
    page opened at its help tab (`?tab=help`).
  - "Period & Pain Tracker" ("Track now"). See
    [`vitals-medications-appointments.md`](./vitals-medications-appointments.md).
- **Endometriosis Learn More** (`/assessments/endometriosis/learn-more`).
  - Opened normally, it's titled "Learn About Endometriosis". It shows a
    hero ("Understand your symptoms. Take the next step.") and four tabs:
    "About", "Symptoms", "Get Help", "Awareness". The About, Symptoms and
    Awareness tabs end with "Start an endometriosis health check", which
    switches to Get Help.
  - Opened with `?tab=help`, it's titled "Endometriosis Health Check" and
    shows only the help content, with no hero or tabs.
  - **Get Help:** "Your health matters", "Understand your symptoms. Know
    your next step.", then two options:
    - **"For myself"** ("I'm 18 or older and completing my own
      assessment.") → `/assessments/endometriosis`. When the
      `endometriosis` entry has `available_for_self: false`, show this
      note instead: "This health check is for women and girls. If you're a
      parent, guardian or authorised adult helping someone under 18,
      continue below."
    - **"For a young loved one"** ("I'm a parent, guardian or authorised
      adult helping someone under 18.") → the dependant picker for
      `endometriosis-dependent` (§2.3).

    Then "The caregiver assessment includes separate consent and
    child-safeguarding steps." and the note "The assessment does not diagnose
    endometriosis. It helps you organise information for clinical discussion
    and follow-up." (no "Why your report matters" accordion).
  - The page ends with the line "Know Your Risk. Take Action Early. Live
    Better."
  - **Awareness:** carries the donation card (see
    [`payments-and-packages.md`](./payments-and-packages.md)).
  - The educational copy on every tab is static text in
    https://staging.mywellnesshealth.co.ke/assessments/endometriosis/learn-more. Copy it
    from there.
- **Cancer hub** (`/assessments/cancer`, on staging https://staging.mywellnesshealth.co.ke/assessments/cancer),
  titled "Cancer Awareness & Screening". Opening the Cancer category lands
  here (Cancer's `entry` is `hub`), paid or not. Its back arrow goes to the
  dashboard.
  - Hero "Understand your cancer screening needs." / "Learn about warning
    signs, review relevant risk factors, and find out which screening
    options may apply to you."
  - First card: "Learn More About Cancer" ("Understand cancer, its risk
    factors, warning signs and when to seek help.", "Learn more") → Cancer
    Learn More below.
  - Then one card per cancer check, showing only those whose `for-me`
    entry has `visible: true`: "{name} Cancer" with the line from the table in §8
    and a "Start health check" link. Cancer `unlocked` → the check
    (`/assessments/<slug>`, which still runs its own gates); not unlocked →
    the Cancer package (`/wellness-packages?service=cancer`).
  - Under the cards: "If you have already been diagnosed with cancer, use
    our free diagnosed-cancer follow-up guidance instead of repeating this
    cancer risk assessment." and the "Already diagnosed? Free Follow-Up"
    button (→ `/wellness-packages?journey=diagnosed`).
  - `entry: "guidance"` (diagnosed): the check cards and that note are
    replaced by one card, "Your Cancer Follow-Up Guidance" ("You told us
    you've been diagnosed with cancer, so the routine cancer risk
    assessments aren't offered. Your follow-up guidance is free.", "View my
    follow-up guidance" → `/wellness-packages?journey=diagnosed`). The
    Learn More card stays.
- **Cancer Learn More** (`/assessments/cancer/learn-more`), titled "Learn
  More About Cancer", opened from the hub's Learn More card. Free for
  everyone; reading it needs no payment or access check. Its back arrow
  goes to the Cancer hub.
  - Hero "Cancer awareness" / "Know Your Risks. Take Action Early. Live
    Better.", a "Why early action matters" card, and a "Do not ignore
    warning signs" box whose "Next steps" button goes where "Explore
    Cancer Health Checks" does (below): the Cancer hub, or the follow-up
    guidance. Disable both until
    `assessments/for-me` has loaded, so nobody is sent the wrong way.
  - Four tabs: "Basics", "Risk Factors", "Symptoms", "Next Steps", each a
    list of accordion items. Basics includes expandable cancer-type and
    treatment groups and a "Stage 0" to "Stage IV" selector that shows one
    stage's description at a time. The static copy (and the six source
    links in the footer) is in
    https://staging.mywellnesshealth.co.ke/assessments/cancer/learn-more. Copy it from there.
  - "Your next step starts with understanding." then "Explore Cancer
    Health Checks" → the Cancer hub (`/assessments/cancer`), paid or not;
    the hub's "Start health check" links handle access. For `entry: "guidance"`
    (diagnosed) the button is "View My Follow-Up Guidance" (→
    `/wellness-packages?journey=diagnosed`) instead. Then "Why your report
    matters", which opens Next Steps at "What happens after your check?".
- **Ebola Learn More** (`/assessments/ebola-screening/learn-more`), titled
  "Learn More About Ebola". While Ebola is paused this is the only Ebola
  screen: there is no Ebola hub, no "Start Ebola Health Check" button, no
  "Health check locked" card and no pathway picker. Don't build them.
  - Four tabs: "Basics", "Symptoms", "Spread", "Next Steps". The static
    copy is in https://staging.mywellnesshealth.co.ke/assessments/ebola-screening/learn-more.
  - At the end, only the "Medical help and guidance" button (`tel:719`).
  - A past Ebola result is still readable from its result screen.

### The old `/sexual-urinary` checker

This on-device checker is gone. Web redirects `/sexual-urinary` to `/assessments/sti-uti`, and
a Sexual & urinary package purchase opens `/assessments/sti-uti` directly. Don't port it.

## 1. Catalog browsing

```
GET  /api/assessments/                        AllowAny — public, pre-signup catalog
GET  /api/assessments/cancer-pre-screening-content/   IsAuthenticated — shared cancer gate/intro copy
GET  /api/assessments/<slug>/                  IsAuthenticated — full question bank
```

An unknown `<slug>` returns `404 {"detail": "Unknown assessment."}` on every
per-slug endpoint (detail, can-start, session).

`GET /api/assessments/` returns one entry per non-`hidden_from_catalog`
config. It's cached globally for 1 hour (`assessments:list:v4`):

```json
[
  { "slug": "breast-cancer", "category": "Cancer", "package_id": "cancer", "service_id": "cancer", "title": "Breast Cancer Risk Awareness", "short_title": "Breast cancer", "tagline": "...", "excluded_gender": "male", "dependant_variant_slug": null },
  { "slug": "endometriosis", "category": "Reproductive health", "package_id": "endometriosis", "service_id": "women", "title": "...", "short_title": "...", "tagline": "...", "excluded_gender": "male", "dependant_variant_slug": "endometriosis-dependent" },
  { "slug": "hypertension", "category": "Metabolic", "package_id": "metabolic", "service_id": "metabolic", "title": "...", "short_title": "...", "tagline": "...", "excluded_gender": null, "dependant_variant_slug": null }
]
```

`package_id`/`service_id` are the category's package and packages-page
service (`null` for a category with none).

The list's `short_title` is the card title in the Metabolic, Mental
Wellbeing and Sexual & urinary lists. The Cancer hub uses its own fixed
names and one-line descriptions instead.

`excluded_gender` comes from the static `GENDER_TERMINATE` map
(`breast-cancer`/`cervical-cancer`/`endometriosis` → `"male"`,
`prostate-cancer` → `"female"`). It isn't computed per user, so don't
filter on it: use the `for-me` `visible`/`available_for_self` fields
(above), which the server works out from the profile.

How the server enforces gender:

- **Breast/cervical/prostate cancer are not blocked or terminated by gender
  any more.** Their rewritten configs no longer
  end the session for a user of the excluded gender. A user of the excluded gender who starts one gets the normal
  questionnaire. Gender only changes which questions are skipped and
  whether a screening recommendation is issued. Hiding the card is purely
  a UI default.
- **`endometriosis`** is the one hard gender gate. A known-male profile is
  refused *before* a session exists, with `code: "gender_ineligible"` plus
  `dependant_variant_slug` (§2.1). `can-start` reports this up front as
  `blocked_reason: "gender_ineligible"`.
- If the profile gender is unknown, nothing is blocked.

`GET /api/assessments/cancer-pre-screening-content/` (cached 1 hour)
returns the copy shared by all 5 cancers.
Web uses it for the pre-screening gate (§2.2), the cancer intro (§8) and
the "Your Cancer History" type list (§8):

```json
{
  "gate": {
    "history_question": "Have you ever been diagnosed with any type of cancer?",
    "type_question": "Which type of cancer were you diagnosed with?",
    "year_question": "What year were you diagnosed?",
    "type_choices": [{"value": "breast", "label": "Breast cancer"}, ..., {"value": "other", "label": "Another type of cancer"}]
  },
  "before_you_begin": {
    "title": "Before You Begin",
    "intro_paragraphs": ["...", "...", "..."],
    "tier_legend": [{"emoji": "🟢", "label": "Green — Right Track", "meaning": "...", "action": "..."}, ...],
    "important_notes": ["...", "Screening does not affect your colour score, ...", "...", "..."],
    "screening_note": "..."
  }
}
```

`tier_legend` is always ordered Green, Yellow, Orange, Red. `type_choices`
holds the 5 assessed cancers (`breast`, `cervical`, `prostate`,
`esophageal`, `colorectal`), 10 other common cancers, and `other` last.

`GET /api/assessments/<slug>/` (auth required — this is the full question
bank including each question's scoring-relevant `insight` text, deliberately
not exposed to an anonymous caller) returns:

```json
{
  "slug": "breast-cancer", "category": "Cancer", "package_id": "cancer", "service_id": "cancer",
  "title": "Breast Cancer Risk Awareness",
  "short_title": "Breast cancer", "tagline": "...", "disclaimer": "...", "reference_prefix": "BC-",
  "understanding_copy": "...",
  "before_you_begin": [],
  "cancer_history_type_code": "breast",
  "encouraging_fact": { "emoji": "💗", "text": "..." },
  "dependant_variant_slug": null,
  "questions": [
    { "key": "gender", "index": 0, "section": "Personal data", "prompt": "What is your gender?", "type": "radio",
      "options": [{"value": "female", "label": "Female"}, {"value": "male", "label": "Male"}],
      "insight": "...", "description": "", "description_bold": [], "description_title": null, "min": null, "max": null,
      "exclusive_value": null, "optional": false, "emergency_on": [], "emergency_text": null }
  ],
  "ctas": [
    { "key": "consultation", "label": "Book a consultation", "service_type": "checkup",
      "service_label": "General health consultation", "price_kes": null, "description": "...",
      "facility_selectable": true }
  ],
  "offline_safety": []
}
```

- `offline_safety` is the Mental health safety wording, `[]` for every other
  assessment. It has the same shape as in the offline download (see "Mental
  health safety" below). Online too, show the first entry whose `when` rule
  matches the answers so far, including the unsaved choice on the current
  question, under the safety check and the "able to proceed?" question.
  Web shows it in a red box below the options as soon as Yes or Unsure is chosen.
- `before_you_begin` is a **list** of `{heading, body}` pages for an
  assessment-specific "Before You Begin" read-through, one page per
  screen. It's `[]` for any config that doesn't set it (today only
  Endometriosis sets it). This is separate from the shared cancer "Before
  You Begin" object in `cancer-pre-screening-content`.
- `cancer_history_type_code` and `encouraging_fact` (`{emoji, text}`) are
  set only for the 5 cancers. Everything else gets `null`.
- `disclaimer` is shown as "**Disclaimer.** …" under the intro/payment
  card, and at the end of the cancer intro's "IMPORTANT DISCLAIMER" (§8).
- `ctas` are the config's bookable services. A result screen's CTA
  (`{key, label}`, §5) is resolved against this list **by `key`** to get
  the `service_type`/`service_label` for a booking. Web's result screen
  does this. `facility_selectable` says whether that booking offers the
  facility picker (see [`bookings-and-consultations.md`](./bookings-and-consultations.md)).
- `emergency_on` lists the option values that call for an urgent warning,
  and `emergency_text` is that warning (`[]`/`null` on most questions;
  today Oesophageal Cancer sets them). See "Emergency warning" under the
  question screen (§3).
- `exclusive_value` is the "None of the above" value for a checkbox
  question: selecting it clears the other options, and selecting another
  option clears it. `optional: true` marks a question that can be left
  blank.
- `description` is plain text, with lines separated by `\n`.
  `description_bold` lists phrases to show in bold. Where a line of
  `description` starts with one of these phrases, render that part of the
  line bold. Some lines start with a phrase that is followed by more text
  on the same line, such as "HPV Test: Looks for…". In those cases only the
  phrase is bold. The list also carries every sub-question heading in the
  text (a line ending in "?" that opens a block and has its explanation on
  the next line, e.g. "Why does it matter?", "What is a Breast
  Ultrasound?"), so render the list as sent. The list is `[]` when nothing is bold.
- `description_title`: when set, show `description` collapsed under this
  title (closed at first, a chevron, a tap opens and closes it), e.g. Breast
  cancer's "What is a clinical breast examination?". `null` means show
  `description` as usual.
- `description_sections`: collapsible parts shown under `description`, in
  order, each `{title, text}`: show only the title (with a chevron) until it
  is tapped, then its text. `[]` for most questions. Cervical cancer's
  immune-system question uses three ("What are these conditions?", "How do
  the medicines affect immunity?", "How does this relate to cervical
  cancer?"), under its visible examples. Cervical cancer's
  `immune_condition` and `screening_history` questions use it.

A `Profile.demo_restricted` account gets every scoring-relevant field
(`insight`, `options`, `min`/`max`, `description`, `description_bold`) stripped to empty/null —
just enough shape to not crash a renderer, never cached under the shared
cache key (computed inline per-request instead, so it never leaks into a
real user's cached response or vice versa).

### Dashboard summary (`GET /api/dashboard/`)

It is mounted at `/api/dashboard/` (not under
`/assessments/`). It returns
`{ profile, assessments, scores, recommendations, payments }`.
`recommendations` is always `[]`, and the
dashboard has no screening-recommendations section. The web dashboard reads
only two of the fields:

- `profile`: `full_name` for the "Hello, {first name}" greeting. The
  Workplace Wellbeing card is driven by `for-me`'s `workplace_wellbeing`
  (above), not by `profile.occupation`.
- `assessments`: the user's 10 most recent `QuestionnaireSession`s (same
  shape as §2). Web no longer shows anything from it.

**The dashboard, top to bottom** (2026-11-03 design, phone and desktop):
"Hello, {first name}" / "Your wellness snapshot"; the **"VIEW OUR
PACKAGES"** card ("Individual or complete wellness packages", "Choose what
works for you", "Explore individual health checks from **KSh {Cancer
base price}/year** or the complete **All-in-One package at KSh {all-in-one
price}/year**." from `GET /api/payments/service-catalog/`, "Explore
packages →" → `/wellness-packages`; hidden when `for-me` says
`adults_only`); **"Public Health Information"** with the **"Ebola"** card
("Learn about Ebola, symptoms and possible exposure.", "Learn more ↗" →
`/assessments/ebola-screening/learn-more`, since Ebola is paused);
**"Explore Health Checks"** (above); the **"Workplace Wellbeing check-in"**
card when it applies (above: "A confidential, three-session check-in on
your work context and wellbeing.", plus " KES {price_kes} to unlock."
when locked, and "View" or "Continue"); Pathway E's dialysis-day card; the
**"BLOOD PRESSURE MONITORING"** and **"BLOOD SUGAR MONITORING"** cards (see
the vitals guide); "My medications"; "My appointments"; and "My Health
Checks & Follow-Up" (§7, without Ebola). There is no "Talk to a care
navigator" card or assessment count any more.

The dashboard's "My Health Checks & Follow-Up" section uses §7's
endpoint, not this one.

## 2. Session lifecycle

```
GET  /api/assessments/<slug>/can-start/
POST /api/assessments/<slug>/session/
POST /api/assessments/<slug>/session/<session_id>/alert-navigator/   -- awaiting_call only, see below
```

### Can I start this?

```
GET /api/assessments/<slug>/can-start/
→ { "allowed": true, "is_test_account": false, "last_completed_at": null, "next_eligible_at": null,
    "blocked_reason": null, "prior_slug": null, "prior_title": null,
    "retake_wait_text": "6 months after completion" }
```

`retake_wait_text` is the retake wait in words, from the server's cooldown
setting. Show it as given. Depression, Anxiety and Stress have no wait: their
`retake_wait_text` is "at any time" and they never return the cooldown block.

The can-start check never errors. It checks these in order and
returns the first one that applies:

| `blocked_reason` | When |
|---|---|
| `"assessment_paused"` | Ebola is disabled until further notice (`EBOLA_ASSESSMENT_PAUSED`), and `ebola-screening-child` is retired for good. Checked first, before anything else. Show Learn More only. Creating a new session or saving answers returns an error; an existing session and its result can still be read |
| `"cancer_diagnosed_blocked"` | Cancer slug and `profile.cancer_diagnosed == true` (§2.2, §8) |
| `"age_ineligible"` | The profile age is under 18, on **any** assessment; or the config has `min_age` (today only `endometriosis`, 18) and the profile age is lower or unknown |
| `"gender_ineligible"` | Known profile gender is excluded **and** the config has a `dependant_variant_slug` (today only a male profile on `endometriosis`) |
| `"ebola_access_required"` | Ebola ("Public health screening") with no access (§4), and there's no session yet or it's still `awaiting_payment`. Never returned while Ebola is paused |
| `"chapter_not_unlocked"` | `workplace-wellbeing-2`/`-3`/`-4` whose previous session isn't completed, or was completed less than 7 x 24 hours ago (§2.4). `prior_slug`/`prior_title` name the previous session |
| `null` with `allowed: false` | An ordinary same-slug retake still inside `settings.ASSESSMENT_REASSESSMENT_COOLDOWN_DAYS` (never `phq9`, `gad7` or `stress`, which have no wait). `next_eligible_at` says when |

If a non-completed session already exists for this slug, the chapter-gap
and cooldown checks don't apply and the result is `allowed: true`: the user
is resuming, not starting. `is_test_account` users skip the Ebola,
chapter-gap and cooldown checks. Nobody skips the first four rows (the
pause and the three clinical gates), including test and
`demo_restricted` accounts. Test accounts never skip payment: a new session
they start is `awaiting_payment` exactly as anyone else's. `is_test_account`
is returned on every response.

Web calls `can-start` on the intro page (blocked screens, §2.1), the result
page (whether to show "Retake this assessment") and each Workplace chapter
card. While Ebola is paused the Ebola Learn More page doesn't need it.

### Starting (or resuming) a session

```
POST /api/assessments/<slug>/session/
Body: {} | { "retake": true } | { "dependant_id": "<uuid>" } | { "manual_dependant_id": "<uuid>" } | { "assisted_patient_id": "<uuid>" }
```

- Omit the body (or send `{}`) for an ordinary page-load/resume check. It
  returns the latest session for this slug (and this
  dependant/patient). If that session was completed **more than the
  cooldown ago**, it creates a fresh one instead.
- **`retake: true` only does anything for an `is_test_account` user.** For
  them it skips the cooldown and creates a fresh session, discarding the
  just-completed one. So only send it when the user taps the real "Retake
  this assessment" button, never on a passive resume. For everyone else
  it's ignored: inside the cooldown you get the old completed session
  back. Web only shows the Retake button when `can-start` says
  `allowed: true`. Mirror that. After a retake, web
  goes to the intro page if the new session is `awaiting_payment` or
  `awaiting_call`, otherwise straight to the questions.
- `dependant_id`/`manual_dependant_id`/`assisted_patient_id` only apply to
  the three picker-only variant slugs (see §2.3).
- Before looking up any session, this checks the dependant/patient id and
  its consent (`dependant_consent_required`, §2.3), then runs the age,
  gender and cancer-diagnosed gates, in that order. They apply on a
  passive re-fetch too, not only on creation.

Returns a `QuestionnaireSession`:

```json
{
  "id": "...", "assessment_slug": "phq9", "dependant": null, "manual_dependant": null,
  "status": "in_progress", "current_index": 0, "total_questions": 13,
  "completion_pct": 0, "reference_number": "", "paid_at": "2026-10-27T10:00:00Z",
  "started_at": "...", "completed_at": null, "navigator_alerted_at": null, "emergency_text": null
}
```

`dependant`/`manual_dependant` are the dependant's id, or `null`. The
assisted-patient id isn't in this payload, so keep it client-side. `total_questions`
counts what the registry injects. For `phq9` that's 13: the safety check
and its "able to proceed?" question, then
`age`, an injected `gender`, then the 9 PHQ items. Always
render from the catalog's `questions`, never a hard-coded count.

Web polls this endpoint every 5 seconds while the session is
`awaiting_payment`, so the screen moves on by itself once payment settles.

**Status state machine** (`QuestionnaireSession.Status`):

```
(cancer only) needs_pre_screening ──(resolve_pre_screening: no / different cancer)──► same as "created" below
                                  └─(resolve_pre_screening: same cancer)──────────────► completed

created ──(no unlock yet)──► awaiting_payment ──(payment settles)──► in_progress ──(terminate_on / all questions answered)──► completed
        └─(already unlocked)───────────────────────────────────────► in_progress
awaiting_payment ──(demo_restricted account pays)──► awaiting_call ──(admin clears demo_restricted)──► in_progress
```

- If an `awaiting_payment` session's category has since been unlocked
  (e.g. by a bundle), it moves to `in_progress` (or `awaiting_call`) on the
  next `POST .../session/`, without charging again.
- A non-cancer session created while the user already has access starts
  directly at `in_progress`, or at `awaiting_call` for a `demo_restricted`
  account.

- `needs_pre_screening` — **only** the 5 cancer slugs ever start here (see
  §2.2); every other slug starts directly at `awaiting_payment`,
  `in_progress` or `awaiting_call`. A user who answered "No" on the
  packages screen never sees their *own* cancer sessions sit here (§2.2).
- `awaiting_payment` — created with no unlock yet. Web shows an
  "Assessment Locked" card with a "Pay with M-Pesa · KES {price}" button;
  see [`payments-and-packages.md`](./payments-and-packages.md) for how this
  flips to `in_progress`.
- `in_progress` — the status answers are meant for. `save_answer` also
  accepts `completed`, and that is **not** a no-op: the answer is
  overwritten and the session re-scored (its score replaced).
  Treat a completed session as read-only on mobile. Answering against
  `needs_pre_screening`, `awaiting_payment` or `awaiting_call` returns
  `400`.
  **One assessment in progress at a time, across every slug** — if this
  user already has a *different* slug sitting at `in_progress`,
  `POST .../session/` fails with:

  ```json
  { "detail": "Finish \"PHQ-9\" before starting a new assessment.",
    "code": "assessment_in_progress", "blocking_slug": "phq9", "blocking_title": "PHQ-9" }
  ```

  Branch on `code` to link the user straight back to resuming
  `blocking_slug` instead of a dead-end error. `needs_pre_screening`/
  `awaiting_payment`/`awaiting_call` sessions don't count as "in
  progress" for this rule — only a real `in_progress` session blocks a new
  one. An `in_progress` session paused for PEP guidance (Sexual & urinary)
  or by an Endometriosis safety pause never blocks, and `is_test_account`
  users skip this rule. This rule is enforced once, here in the service layer, so it holds
  identically for web, the WhatsApp bot, and mobile — never re-implement it
  client-side as the sole guard.
- `completed` — scored (`RiskScore` row created), report-generatable. Web's
  intro page redirects straight to the result screen.
- `awaiting_call` — paid, but `Profile.demo_restricted` is true, so the
  session is never unlocked into `in_progress`; a human completes it by
  phone. Self-heals into `in_progress` the next time this endpoint is
  called after an admin clears the flag. Web shows an **"Alert Health
  Navigator"** button on this screen
  (`https://staging.mywellnesshealth.co.ke/assessments/<slug>`). It calls
  `POST .../session/<session_id>/alert-navigator/` (no body), which stamps
  `navigator_alerted_at` and returns the session. The ops email is sent
  later by Celery. Calling it again is a silent no-op. Calling it on any
  other status returns `400`. Use `navigator_alerted_at != null` to show
  the "alerted" state.

**Never show or go back to `age` or `gender`.** They come from the verified ID, so the session
answers them itself, including on a retake. Every key in the session's `locked_question_keys` is
left out of navigation. Cancer sessions also
auto-reuse shared answers the same user gave on another cancer session in
the last 24 hours: BMI, tobacco, alcohol, activity and some symptoms
(`SHARED_SESSION_VARIABLE_KEYS`). Answering `gender` updates
`Profile.gender`.

### Carrying an assessment between the app, the website and WhatsApp

A session lives on the server, so the same assessment can be started in one place and
continued in another: the app, the website (https://staging.mywellnesshealth.co.ke/) or the
WhatsApp bot. Answers are saved as they are given; nothing is copied between channels.

- **Never cache the current question.** Each time an assessment screen opens or the app comes
  back to the foreground, reload the session (`POST .../session/`, `GET .../answers/`) or, for
  Endometriosis, the flow state and screen (`GET .../endometriosis/`, `.../endometriosis/screen/`),
  and show the question the server says is current. The person may have answered more on the
  website or in WhatsApp in the meantime. If the session is now `completed`, open the result.
  The website does the same and says "You continued this assessment on WhatsApp. Here's where
  you are now." when it finds the session has moved on.
- **`whatsapp_continue_url`** (on the session, the Endometriosis flow state and each health-check card): a link that
  opens the My Wellness Health WhatsApp bot with "Continue my <assessment> health check" typed
  in. Show the "Continue via WhatsApp" button (the same button as on the health-check cards) under
  the questions when it isn't null, and open the link as-is. It is null when the bot isn't set up, the session isn't in
  progress, or the assessment runs only on the website (Sexual & Urinary Health). The bot picks
  up the assessment where it was left.
- **WhatsApp to the app or website:** in the bot, replying "web" during an assessment sends a
  one-time sign-in link that opens that assessment on the website where it was left. The app
  needs nothing extra: opening the assessment reloads the session as above.



All of these are `400` from `POST .../session/`:

```json
{ "detail": "This assessment is only available to users aged 18 and over.", "code": "age_ineligible" }
{ "detail": "This assessment is not available for your profile. If you're completing it for your daughter, use the dependant assessment instead.", "code": "gender_ineligible", "dependant_variant_slug": "endometriosis-dependent" }
{ "detail": "This self-assessment isn't available based on your profile. Please continue following your doctor's existing treatment plan.", "code": "cancer_diagnosed_blocked" }
{ "detail": "Consent is required before starting this assessment for this dependant.", "code": "dependant_consent_required" }
{ "detail": "Finish \"PHQ-9\" before starting a new assessment.", "code": "assessment_in_progress", "blocking_slug": "...", "blocking_title": "..." }
```

What web's intro page shows for each, checked in this order. `age_ineligible`,
`gender_ineligible` and `cancer_diagnosed_blocked` also trigger from the
matching `can-start` `blocked_reason`.

- `age_ineligible`, on `endometriosis`/`endometriosis-dependent`: a
  caregiver-information screen, "Information for
  Mothers, Parents and Caregivers: Young People Aged 17 and Under". It
  covers what to look out for, how to support the young person, and an
  urgent-help box, then ends with "Back to assessments". The copy is fixed
  text in https://staging.mywellnesshealth.co.ke/assessments/endometriosis. Copy it verbatim.
- `age_ineligible`, on any other slug (an under-18 account): **"This
  assessment is for adults"**, "My Wellness Health assessments are for
  adults aged 18 and over. A parent or guardian can complete the
  Endometriosis Health Check for a young person from their own account."
  and a "Back to dashboard" button.
- `dependant_consent_required`: "Choose a dependant first" ("This
  assessment is completed on behalf of one of your dependants. Choose
  who it's for and confirm consent before continuing."), with a "Choose a
  dependant" button to `/assessments/<slug>/dependants` — or, for an
  assisted session (`ebola-screening-assisted`, started for an
  adult patient; paused with Ebola), to `/assessments/<slug>/adult-patients` (§2.3).
  This code covers every dependant/patient
  eligibility or consent failure: not linked to your account, too old,
  the caregiver isn't a verified adult, or no consent yet.
- `gender_ineligible`: "Not available for your profile" ("This assessment
  is not available for your profile. If you're completing it for your
  daughter, use the dependant assessment instead."). A "Continue for a
  dependant" button goes to `dependant_variant_slug`'s dependant picker.
- `cancer_diagnosed_blocked`: "Not available for your profile" ("Cancer
  screening assessments aren't available on your account. Please continue
  following your doctor's existing treatment plan.") with a "Back to
  assessments" button. The free diagnosed-cancer guidance (§8) is offered
  from the Cancer hub, not from this screen.
- `assessment_in_progress`: "Finish your other assessment first", showing
  `detail`, with "Resume that assessment" (→ `/assessments/<blocking_slug>`)
  and "Back to assessments".

"Back to assessments" goes to the category list: the Cancer hub for
Cancer, the category list for Mental health and Sexual & urinary, and
`/assessments` for everything else.

Any other `SessionError` is `400 {"detail": "..."}` with **no `code`**.
Examples:

- "This assessment requires selecting a dependant." / "This assessment
  requires selecting a patient." (a `requires_*` slug without an id)
- "This assessment does not support a dependant." / "This assessment does
  not support an assisted patient." (an id sent to a slug that takes none)
- "Select only one dependant."
- "The Ebola assessment is currently unavailable." (Ebola paused, and no
  session exists yet)
- "Please complete Session 1 before starting this session." (Workplace Wellbeing; the title is "Session 2" or "Session 3" for the later sessions)
- "This session isn't available yet — it unlocks <ISO datetime>."

For the two chapter errors (and a retake cooldown) `can-start` is
blocking, and web shows its intro card with the "Not yet available" panel
from `can-start` (§2.4). Any other session error without a handled code
gets a dedicated screen: a warning icon, **"We couldn't open this
assessment"**, the error's `detail` (or "Something went wrong. Please try
again."), **Try again** (re-requests the session; "Trying again…") and
**Back to assessments**.

The dependant/patient list and consent endpoints (§2.3) return
`400 {"detail": "slug is required.", "code": "slug_required"}` when `slug`
is missing.

### 2.2 The cancer pre-screening gate (5 cancer slugs only)

A brand-new session on `breast-cancer`/`cervical-cancer`/`prostate-cancer`/
`esophageal-cancer`/`colorectal-cancer` starts at `needs_pre_screening`, not
`awaiting_payment` — the user must answer a cancer-history intake (has the
*same* cancer already been diagnosed?) before ever being shown a pay button
or a question. Collect these three fields in your own local UI (mirroring
`https://staging.mywellnesshealth.co.ke/assessments/<slug>`, which uses
the `gate` questions and `type_choices` from
`cancer-pre-screening-content`), then resolve in one call:

```
POST /api/assessments/<slug>/session/<session_id>/pre-screening/
Body: { "prior_cancer_history": "yes"|"no", "prior_cancer_type": "breast"|"cervical"|...|"other", "prior_cancer_year": 2019 }
→ QuestionnaireSession (now awaiting_payment / in_progress / awaiting_call, OR already completed)
```

Web sends only `prior_cancer_history` for "No". For "Yes" it sends
`prior_cancer_type` (required) and `prior_cancer_year` (optional, omitted
when blank).

**The gate screen** (on staging: start a cancer check from https://staging.mywellnesshealth.co.ke/assessments/cancer):

- Back link to the category, then `title` and `tagline`.
- A "Your Health Information" pill, "Let's understand your health
  history" and "Your answers help us provide a more personalised
  assessment and guidance."
- `gate.history_question` with two options:
  - "Yes" ("I have been diagnosed with cancer in the past.")
  - "No" ("I have not been diagnosed with cancer.")
- On "Yes", a "Diagnosis details" box ("Please provide details about your
  cancer diagnosis.") with:
  - `gate.type_question` as a dropdown of `type_choices` ("Select cancer
    type").
  - `gate.year_question` as a dropdown from this year back to 1940
    ("Select year (e.g. 2020)").
- "Continue" ("Submitting…" while sending). A failure shows the error
  `detail`.

If `prior_cancer_history=="yes"` **and** `prior_cancer_type` matches *this*
assessment's own cancer type, the session completes immediately — no
payment, no questionnaire — with a "continue with your treating clinician"
result, and the response has `status: "completed"`. That result is `kind: "generic"` with
`severity: "neutral"`. Any other answer resolves exactly like a normal
session creation (payment gate or immediate unlock), and the history is
kept on the session as clinical context. Calling this on a session that
isn't `needs_pre_screening` returns
`400 {"detail": "This session has already been screened."}`. A missing or
invalid `prior_cancer_history` is rejected by the serializer as a field
error, `400 {"prior_cancer_history": ["..."]}`, not a `detail`.

Web's intro page (`https://staging.mywellnesshealth.co.ke/assessments/<slug>`) loads the
config, `can-start` and `POST .../session/` (plus
`cancer-pre-screening-content` for a cancer). The session's `intro_steps` lists the screens to show, in order: `pre_screening`, `cancer_intro`, `encouraging_fact`, `before_you_begin`, `locked` and `entry`. Then:

0. A `completed` session goes straight to the result screen. A blocking
   error goes to its screen (§2.1).
1. The pre-screening gate while `status == "needs_pre_screening"`.
2. The cancer intro (§8). Cancer only.
3. The Encouraging Fact (§8). Cancer only, when `encouraging_fact` is set.
4. The config's own `before_you_begin` pages (today only Endometriosis).
   Each page has a "Before You Begin · {short_title}" kicker, "{n} of
   {total}", `heading` and `body`, and "Back" / "Continue" ("Continue to
   assessment" on the last page). The back link reads "All assessments".
   An unpaid user can read these before paying.
5. The plain intro card, when the session is `awaiting_payment` or
   `awaiting_call`, or `can-start.allowed` is `false` (below). Steps 2–4
   are skipped for `awaiting_call`.
6. The health-check entry screen, when `intro_steps` includes `entry`
   (Diabetes, Hypertension, Depression, Anxiety, Stress; Sexual & Urinary
   shows it at the top of its own flow). See "The entry screen, every
   time" below.
7. Otherwise, straight into `/start` (the question screen). There's no
   per-assessment disclaimer tick or "Start assessment" click any more
   (removed 2026-10-29).

Steps 2–4 and 6 use local-only acknowledgements, so they reappear on every
fresh visit by design.

**The entry screen, every time.** When `intro_steps` includes `entry`, show
the assessment's entry screen each time an unfinished, paid check is
started or continued, immediately before the questions, whatever opened
it (the same rule as the cancer intro below). Nothing on it is sent to the
API: it's a client-side gate. Its "Continue to health check" button stays
disabled until the person ticks the health-and-safety acknowledgement, and
the line under it says what's missing. Build each one exactly as the web
shows it (copy the wording from these pages):

| Assessment | Staging page |
|---|---|
| Diabetes | `https://staging.mywellnesshealth.co.ke/assessments/diabetes` |
| Hypertension | `https://staging.mywellnesshealth.co.ke/assessments/hypertension` |
| Depression (`phq9`) | `https://staging.mywellnesshealth.co.ke/assessments/phq9` |
| Anxiety (`gad7`) | `https://staging.mywellnesshealth.co.ke/assessments/gad7` |
| Stress | `https://staging.mywellnesshealth.co.ke/assessments/stress` |
| Sexual & Urinary (female or male version from the profile's sex) | `https://staging.mywellnesshealth.co.ke/assessments/sti-uti/start` |

Each has: a hero (eyebrow, title, intro, Self-paced / Confidential /
Guidance-led), a three-step path, a result explainer, four "What you'll
get" cards, an "IMPORTANT DISCLAIMER" (open on the three Mental Health
screens, closed on the others), the acknowledgement tick, a "Prefer
WhatsApp?" card (WhatsApp support, `254706349849`, with a fixed message)
and "Continue to health check". The result explainer is:
- Diabetes and Hypertension: "Know your result · What the colours mean",
  the four colours as one list (Green — Right Track, Yellow — A Few Areas
  Need Attention, Orange — Clinical Follow-Up Needed, Red — Urgent
  Evaluation Needed, each with its one-line meaning); tapping one opens
  its description under the list; then "Screening is scored separately."
- Mental Health: "Understanding your result" with Mild / Moderate /
  Severe as example chips and the note under them.
- Sexual & Urinary: "Understanding your result" with the possible care
  pathways (the female version adds "Vaginal irritation / yeast-related
  symptoms") and the note under them.

Back goes to the previous screen (the assessment list), never to the
intro page, which would forward straight here again. The WhatsApp bot
sends the same screen as messages and asks "Reply 1 to confirm" before the
first question (Sexual & Urinary runs on the web).

**The cancer intro is never skipped.** When a session's `intro_steps`
includes `cancer_intro`, show its screens each time someone starts *or
continues* that assessment, whatever opened it: the assessment list, a
"Continue" button on a health-check card, a push notification, a deep
link, a retake, or the app being closed and reopened. Never open the question screen directly for such a session —
open the intro instead, and go to the questions only once the person has
finished it on that visit. On the web, the question page
(`https://staging.mywellnesshealth.co.ke/assessments/<slug>/start`) sends
anyone who didn't come straight from the intro back through it, including
after a refresh. The same applies to the WhatsApp bot, which sends the
intro and asks for the Terms agreement every time a cancer assessment is
picked from the menu.

**The plain intro card**, top to bottom:

- Back link (the category name for Cancer, Mental health and Sexual &
  urinary, otherwise "All assessments").
- A hero with the `category` chip, `title`, `tagline` and "5–10 minutes".
- Three tiles:
  - "5–10 minutes" / "Short, self-paced questions."
  - "Confidential" / "Only you and your clinician see your answers."
  - "PDF report" / "Personalised report at the end."
- If `can-start` says `chapter_not_unlocked`: a **"Not yet available"**
  panel (§2.4).
- If `can-start` is `allowed: false` for any other reason: a
  **"Re-assessment available later"** panel. "You completed this
  assessment on {last_completed_at}. You can retake it from
  {next_eligible_at} ({retake_wait_text})." Then "View your last
  report" (→ the result screen).
- One of three blocks:
  - `awaiting_call`: the navigator block (below).
  - `awaiting_payment`: the **"Assessment Locked"** card, filled from the
    session's `payment_offer` (`price_kes`, `access_months`, `payable`,
    `ineligible_reason`). It reads "Complete payment of **KES
    {price_kes}** to unlock this assessment and every other {category
    label} assessment for {access_months} months." The category
    label is "Cancer Awareness and Screening", "Hypertension and
    diabetes", "Mental health and wellness", "Reproductive health", or
    the raw category name for Workplace wellbeing. Then a "Pay with
    M-Pesa · KES {price_kes}" button, disabled unless `payable` is true,
    and "🔒 Secure Safaricom STK Push — no manual code entry.".
    - **Sexual & urinary** is different. If `payment_offer.age_required`
      is true it first asks "Your age" and fetches the offer for that age
      (see [`payments-and-packages.md`](./payments-and-packages.md)).
      When the offer has an `ineligible_reason`, show it in red. When it
      has a price, the text is "Complete payment of **KES {price_kes}**
      to unlock this assessment for {access_months} months." Never
      hard-code the months, the age limit or the price.
    - **`endometriosis`/`endometriosis-dependent`** also get "Apply for
      endometriosis subsidy if you can't afford it". A pending application
      replaces it with "Your subsidy application is under review…". A
      rejected one adds "Your previous subsidy application wasn't
      approved…".
    - The price (`payment_offer` on the session), the
      M-Pesa dialog, the "Opening your assessment…" outcome screen and
      the subsidy are all in
      [`payments-and-packages.md`](./payments-and-packages.md). After
      payment confirms, the 5-second session poll flips the session to
      `in_progress` and web opens `/start`.
  - Otherwise: a "Start assessment" / "Resume assessment" button
    (`current_index > 0`), disabled while `can-start.allowed` is `false`.
- "**Disclaimer.** {disclaimer}", keeping its line breaks.

**The navigator block** (`awaiting_call`):
"Payment received".

- Before alerting: "When you're ready to complete this assessment over the
  phone, let our team know." with an "Alert Health Navigator" button
  (`alert-navigator`, §2).
- Once `navigator_alerted_at` is set: "A member of our team will call you
  at **{profile phone}** within one business day to complete this for you
  over the phone." and "Nothing else to do on your end for now."

**Asked once, up front (2026-10-30):** the packages screen now asks "Have
you ever been diagnosed with cancer?" before a Cancer purchase, via
`PATCH /api/auth/cancer-diagnosis/` (see
[`account-and-profile.md`](./account-and-profile.md) §4a). The two answers
change this gate:

- **"No"** (`profile.cancer_diagnosed == false` *and*
  `profile.cancer_diagnosed_declared_at != null`): the server answers this
  gate as `"no"` itself. The user's **own** cancer sessions come back
  already past `needs_pre_screening` (`awaiting_payment`/`in_progress`),
  with `prior_cancer_history: "no"` recorded. Don't show the gate UI —
  just branch on the status you get back.
- **"Yes"** (`profile.cancer_diagnosed == true`): every Cancer assessment
  is blocked with `code: "cancer_diagnosed_blocked"` (§2.1). The Cancer
  hub offers the free diagnosed-cancer follow-up guidance instead (§8).
- **Never answered** (`cancer_diagnosed_declared_at == null`): the gate
  works exactly as described above.

### 2.3 Dependant and assisted-patient variants

Three slugs require picking who the assessment is actually about, while
the authenticated user stays the session owner/answerer throughout:

- `endometriosis-dependent` ("For a young loved one") and
  `ebola-screening-child` ("For my child") — `requires_dependant`. Web
  opens `/assessments/<slug>/dependants`. Pass `dependant_id` (a real
  AfyaConnect-verified `AfyaConnectDependant`) or `manual_dependant_id`
  (self-declared, no AfyaConnect record).
- `ebola-screening-assisted` ("For an adult loved one") —
  `requires_adult_proxy`. Web opens `/assessments/<slug>/adult-patients`.
  Pass `assisted_patient_id` (self-declared `ManuallyAddedAdultPatient`; no
  AfyaConnect-verified equivalent exists for an adult).

While Ebola is paused, only `endometriosis-dependent` is reachable;
`ebola-screening-child` is retired for good. The Ebola parts below
describe the API for when Ebola returns.

Supporting endpoints (all take the `slug`, scoped per-slug so a consent for
one variant assessment never silently reads as valid for another):

```
GET  /api/assessments/dependants/?slug=<slug>                              -- AfyaConnect-verified dependants
POST /api/assessments/dependants/<id>/consent/   { "slug", "minor_participation" }
GET  /api/assessments/manual-dependants/?slug=<slug>                       -- self-declared dependants
POST /api/assessments/manual-dependants/         { "slug", "first_name", "date_of_birth", "relationship" }
POST /api/assessments/manual-dependants/<id>/consent/   { "slug", "minor_participation", "caregiver_declaration"? }
GET  /api/assessments/adult-patients/?slug=<slug>
POST /api/assessments/adult-patients/            { "slug", "first_name", "age", "relationship" }
POST /api/assessments/adult-patients/<id>/consent/   { "slug", "authority_basis", "report_access_authorized" }
```

Response shapes:

- AfyaConnect dependant:
  `{ id, first_name, last_name, relationship, age, has_consent }`. Only
  dependants under 18 whose AfyaConnect relationship is "child" are listed.
- Manual dependant: `{ id, first_name, date_of_birth, relationship, age, has_consent, caregiver_declaration_enabled }`.
  `relationship` is one of `mother`, `father`, `guardian`, `sibling`,
  `other`. `caregiver_declaration_enabled` says whether a `sibling`/`other`
  caregiver may send a `caregiver_declaration` for `endometriosis-dependent`
  (its shape is under "Consent" in the Endometriosis section later in this
  file).
- Adult patient: `{ id, first_name, age, relationship, has_consent }`.
  `relationship` is one of `spouse_partner`, `parent`, `sibling`, `child`,
  `other`. `age` is 0–120, but the server only accepts an adult (18+) for
  this flow.
- `has_consent` is scoped to the `slug`. On the add POSTs the `slug` is
  optional and only feeds `has_consent` in the response; web always sends
  it.
- Enum values for the consent POST bodies, with web's option labels:
  - `minor_participation`: `together` ("Together, right now"),
    `unavailable` ("{name} isn't available right now"),
    `declined` ("{name} has declined to take part").
  - Adult `authority_basis`: `patient_consented` ("The patient has
    consented directly"), `lawful_representative` ("I am their verified
    lawful representative").
  - `report_access_authorized` defaults to `false`.
- Both POST-to-add and POST-consent return `201`.

Web's flow: list the people for this `slug`. Picking someone with
`has_consent: true` goes straight to `/assessments/<slug>?dependantId=…`
(or `manualDependantId=` / `assistedPatientId=`), and that id is sent on
`POST .../session/`. Without consent, web shows the consent step, POSTs
it, then continues the same way. A newly added person goes straight to
their consent step. The id stays on every later screen (intro, questions,
result, Retake) so each call uses the same dependant/patient.

**"Assess a Dependant"** (`/assessments/<slug>/dependants`):

- **List.** "Who is this assessment for?" / "Choose one of your
  dependants below, or add a new one if they're not listed yet."
  - The AfyaConnect dependants come first, then the manual ones. Each card
    shows the name and "{relationship} · {age} years old", with a "Ready"
    badge (`has_consent`) or "Consent needed". A manual relationship shows
    its label: "Mother", "Father", "Legal guardian", "Adult sister or
    brother", "Other authorised adult caregiver".
  - "Add another dependant" sits under the list.
  - With nobody listed: "No dependants added yet" ("If they're a verified
    AfyaConnect dependant, sync your AfyaConnect details again from your
    account page -- or just add them yourself below.") and "Add a
    dependant".
- **Add form.** "Add the young person you're completing this assessment
  for. They'll be saved to your account for future assessments too." Fields:
  - "First name" (e.g. Amani).
  - "Date of birth" (not in the future).
  - "Your relationship to them".

  Then "Continue" ("Adding…"). A failure shows the error `detail`.
- **Consent step.** It opens with "← Choose a different dependant" and the
  person's card, then an explanatory note:
  - AfyaConnect: "Being a relative, including an aunt or older sister,
    does not automatically establish authority to consent. This flow
    currently only supports a parent or legal guardian completing this
    assessment for their own child, verified through your own AfyaConnect
    record."
  - Manual: "{name} isn't yet a verified AfyaConnect dependant, so this is
    based on what you've told us. By continuing, you confirm you're an
    authorised adult caregiver responsible for their care and that what
    you've entered is accurate."

  Then "Is {name} able to take part right now?" with the three
  `minor_participation` options. Each has a hint:
  - "{name} is with you and can describe their own symptoms and
    choose their own pain score."
  - "You'll answer based on what you know -- never guess an answer they
    haven't shared with you."
  - "That choice is respected. You can still get general guidance for
    your concerns."

  A required tick box follows:
  - AfyaConnect: "I confirm I am {name}'s parent or legal guardian and
    consent to processing their health information for this assessment
    and its report."
  - Manual: "I confirm I am {name}'s {relationship label, lower-cased}
    and consent to …".

  Then "Confirm and continue" ("Confirming…").
- **Consent step for `endometriosis-dependent`** is different (see
  `https://staging.mywellnesshealth.co.ke/assessments/endometriosis-dependent/dependants`):
  - After the person's card, a box with a "Privacy and permission" kicker
    and a heading:
    - A parent or guardian (an AfyaConnect dependant, or a manual
      `mother`/`father`/`guardian`): **"Parent / guardian consent"**, "As
      {name}'s parent or legal guardian, confirm permission before health
      questions begin."
    - A manual `sibling`/`other` with `caregiver_declaration_enabled`:
      **"Caregiver declaration"**, "You may help {name} complete the
      questions. Tell us the basis on which you are doing so."
    - A manual `sibling`/`other` without it: **"Parent / guardian approval
      required"**, "You may help {name} complete the questions, but a
      parent or legal guardian must provide the required consent."
  - "Will {name} help describe their symptoms?" with "Yes, we will
    complete this together" (`together`), "Not available right now"
    (`unavailable`) and "{name} does not want to take part"
    (`declined`), with no hints.
  - A `sibling`/`other` without the declaration sees "**Direct guardian
    approval is still required.** The caregiver cannot approve their own
    request on behalf of a parent or legal guardian. Ask their parent or
    legal guardian to complete this from their own account." and cannot
    continue.
  - With the declaration on: "Which of these applies to you?" — "A parent
    or legal guardian has given me permission." (then "Parent or
    guardian's name" and "Parent or guardian's phone number"), "I am
    {name}'s main caregiver and no parent or legal guardian is
    available." (then "Why is no parent or legal guardian available?"),
    or "Neither of these".
  - A caregiver who can't continue (no declaration, or "Neither of these")
    sees the warning signs from `D-S1` ("If {name} has any of these now,
    visit an emergency-capable healthcare facility immediately:") and
    `D-S2` ("Seek healthcare assessment today for any of these:"), each
    listing that question's options except its last ("none") one, and no
    button. Don't call the consent endpoint.
  - Otherwise the required tick box reads "**I am {name}'s parent or legal
    guardian** and I consent to the collection and use of their health
    information for this health check, report and care navigation,
    subject to the privacy notice." For a declaring caregiver: "I confirm
    this is true. I consent to the collection and use of {name}'s health
    information for this health check, report and care navigation,
    subject to the privacy notice. I understand this does not replace a
    clinician's assessment or a parent's or guardian's legal authority."
  - A second required tick box: "I understand this questionnaire does not
    diagnose endometriosis and does not replace a medical consultation.",
    then the note "Where possible, let {name} rate their own pain. Never
    guess unknown symptoms." Choosing `declined` adds "Respect the young
    person's decision. Seek professional advice for concerning symptoms."
    and blocks continuing.
  - The button reads "Continue to safety check" ("Confirming…").

**"Assist an Adult Loved One"** (`/assessments/<slug>/adult-patients`):

- **List.** "Who is this assessment for?" / "Choose the adult loved one
  below, or add them if they're not listed yet."
  - Cards show the name and "{relationship label} · {age} years old",
    with "Ready" or "Consent needed". The relationship labels are
    "Spouse or partner", "Parent", "Sibling", "Son or daughter", "Other
    authorised adult helper".
  - "Add another person" sits under the list.
  - With nobody listed: "No one added yet" ("Add the adult loved one
    you're assisting to get started.") and "Add a person".
- **Add form.** "Add the adult loved one you're completing this assessment
  for. They'll be saved to your account for future assessments too."
  Fields:
  - "First name" (e.g. Jane).
  - "Age" (18–120; the button stays disabled under 18).
  - "Your relationship to them".

  Then "Continue".
- **Consent step.** "← Choose a different patient", then "Being a
  relative, including a spouse or sibling, does not automatically
  establish authority to consent on someone else's behalf. The patient's
  own consent, or an established lawful representative basis, is
  required before you continue."
  - "On what basis are you assisting {name}?" with the two
    `authority_basis` options. Their hints are "They know you're
    completing this and have agreed to it." and "E.g. a formally
    appointed representative when the patient cannot consent
    themselves."
  - A required tick box: "I confirm the patient consent or lawful
    authority above is accurate and consent to processing {name}'s
    health information for this assessment."
  - An optional tick box that sets `report_access_authorized`: "Also
    authorise me to view {name}'s report. (Helping with answers does not
    automatically authorise report access -- this is a separate
    permission.)"
  - "Confirm and continue".

Consent must exist before `POST .../session/` with the matching id
succeeds, otherwise it raises `DependantConsentError` →
`{"code": "dependant_consent_required"}`. Sessions are scoped per
dependant/patient. One child's session is never handed back for another,
and none of them appear in §7's health checks.

### 2.4 Workplace Wellbeing sessions (`workplace-wellbeing-2`/`-3`/`-4`)

Replaced on 2026-11-26. The old `corporate-wellbeing-1`/`-2`/`-3` chapters are retired:
their past sessions and results stay readable, but `can-start` returns
`blocked_reason: "assessment_paused"` and no new session can be created.

The programme has four sessions. Session 1 is the employee's choice of ONE of `phq9`,
`gad7` or `stress`, included in Workplace Wellbeing access. Sessions 2, 3 and 4 each unlock
exactly 7 x 24 hours after the previous session's `completed_at` (Session 2 after Session 1),
on server time. Show the server's `next_eligible_at` in Nairobi time; never compute it.
An emergency pause leaves a session `in_progress`, so it never unlocks the next one.

`can-start` on a session that isn't open yet returns `blocked_reason: "chapter_not_unlocked"`
with `prior_slug` (`"session1"`, `workplace-wellbeing-2` or `-3`) and `prior_title`
("Session 1", "Session 2", "Session 3"). `POST .../session/` too early returns a code-less
`400` (§2.1). Test accounts skip the wait.

The hub, the Session 1 choice, the Workplace Context profile, each session's flow and the
employer report all have their own endpoints: see
[reference-workplace-wellbeing.md](reference-workplace-wellbeing.md). How the website does it:
https://staging.mywellnesshealth.co.ke/assessments/corporate-wellbeing

## 3. The question-answer loop

**Show options exactly in the order the server sends them.** The server already orders them:
an "I have never ...", "No, I have never ..." or "Never tested" answer first, then Yes, then No,
then the rest. Don't sort or regroup
them in the app.

```
GET  /api/assessments/<slug>/session/<session_id>/answers/
POST /api/assessments/<slug>/session/<session_id>/answers/
```

Both endpoints are owner-scoped. Someone else's session, or a slug
that doesn't match the session, returns `404`.

`GET .../answers/` returns every answer so far, ordered by `question_index`:
`[{ "question_key": "age", "question_index": 1, "answer": 42, "answered_at": "..." }, ...]`.
This includes auto-answered and seeded rows. It also includes extra
non-question rows, such as `weight_kg`/`height_cm` from a `bmi` answer and
answers carried over from a prior chapter. Match rows to questions by
`question_key`, not by position.

**Web's pattern is one `POST .../answers/` call per question answered,
immediately, no local batching.** Replicate this.

```
POST /api/assessments/phq9/session/<session_id>/answers/
Body: { "question_index": 0, "answer": "2" }
→ { "next_index": 1, "terminate": false, "completed": false, "reference": null, "emergency_text": null }
```

- `answer` is a bare JSON value matching the question's own type (a string
  option value for `radio`, a number for a numeric question, etc.) — not
  wrapped in any envelope of its own.
- `next_index` is where to render next — **not necessarily
  `question_index + 1`.** The server evaluates every subsequent question's
  `skip_if`/`auto_answer_if` against all answers given so far and may skip
  several, or auto-answer one invisibly, before landing on the next one a
  human actually needs to see.
- `terminate: true` means this exact answer matched the question's
  `terminate_on` — the session is `completed` right now, with no more
  questions, regardless of how many remain in the catalog.
- `completed: true` (with or without `terminate`) means route straight to
  the results screen; `reference` is the session's generated reference
  number (assigned on first completion only).
- **`gender` and `age` can't be changed on any assessment.** `save_answer` rejects a replay of either
  once the session has passed it (`SessionError`, no special code). Every other
  question *can* be revisited; changing an earlier gating answer correctly
  re-reveals/re-hides/clears whatever came after it.
- `question_index > session.current_index` (answering ahead of where the
  session actually is) is rejected outright — never let the UI get ahead
  of the server's own `current_index`.
- `question_index` must be 0–200 (serializer), and `answer` must pass the
  question's own validation (`is_answer_valid`: option values, `min`/`max`,
  required-ness).
- Every rejection is a code-less `400 {"detail": ...}`. The messages are:
  - "Please answer the previous question first."
  - "Please answer this question before continuing." (invalid value)
  - "Invalid question."
  - "Please complete payment before answering questions."
  - "Please complete the cancer-history screening before answering questions."
  - "Session not active."
  - "This answer can no longer be changed."
  - "Please enter your weight and height." / "Weight must be 20-400 kg and
    height 80-250 cm." (a `bmi` answer)
  - "The Ebola assessment is currently unavailable." (Ebola paused)
  - "Please complete this assessment in the My Wellness Health app or
    website." (`sti-uti`, `sti-uti-followup` and Endometriosis, which use
    their own flows, not this endpoint)
  - "This session is missing its unlock timestamp and cannot accept
    answers — please contact support."
- Mental health (`phq9`/`gad7`/`stress`) always opens with an injected
  safety check. Answering "Yes"/"Unsure" shows an
  "are you able to proceed?" question. Answering "no" to that terminates
  the session with the "Immediate support recommended" result. Answering
  "yes" continues the questionnaire, but the result stays at the crisis
  tier.

### The question screen (`/assessments/<slug>/start`)

**Time-frame section label.** A question's `section` that starts with "Over the last" (e.g.
"Over the last 14 days…" on Depression and General Anxiety Disorder, "Over the last 30 days…" on
Stress) shows as a pill that glows slowly (a 4.4-second cycle), like the Period & Pain Tracker
button on the Endometriosis results, in the category's colours: background `#f5f3ff`, border
`#ddd6fe` and glow `#6d28d9` for Mental Health. No glow when the device asks for reduced motion.

The question screen is `https://staging.mywellnesshealth.co.ke/assessments/<slug>/start`.
Mirror it.

- **Redirects.** It renders `questions[current_index]` from the session.
  - `completed` → the result screen.
  - `needs_pre_screening`, `awaiting_payment` or `awaiting_call` → back
    to the intro.
  - After each save it renders `next_index` straight away, without
    waiting for a refetch.
- **Header.**
  - `short_title` over "My Wellness Health". Tapping it returns to the
    intro.
  - "Your Assessment" and an **"Exit"** button. Exit opens "Exit
    assessment?" ("Progress saved. You can resume this assessment any time
    from the assessments page — you'll continue from where you left off."),
    with "Stay" and "Exit & save progress". Anywhere an assessment says its
    answers are kept (a paused Endometriosis check, the status line), it
    reads "Progress saved". Exit goes to the Cancer hub for Cancer, the category list
    for Mental health and Sexual & urinary, otherwise `/assessments`.
  - A section box: the current `section` name, "In progress", one bar per
    distinct `section` in catalog order, and "Progress by section, not by
    number of questions".
  - Endometriosis and Sexual & urinary don't use this question screen.
    See "Endometriosis Health Check" and "Sexual & Urinary Health Check
    V15" later in this guide.
- **The question card.**
  - The `section` kicker, `prompt` as the heading, then `description`,
    with any `description_bold` phrases in bold.
  - For checkbox questions, "Select all that apply." is stripped from the
    prompt and description, because the options show it.
  - A **"Why we ask this question"** accordion holds `insight` (hidden
    when empty).
  - **"Back"** and **"Next"** ("Finish" on the last question, "Saving…"
    while saving).
  - "Next" stays disabled until the answer is valid (web mirrors the server's check). A failed
    save shows the error `detail`.
- **Back.** It walks back to the nearest earlier question that has a
  stored answer (skipped questions have none), skipping any in the session's
  `locked_question_keys`, which are never shown.
- **What each `type` sends as `answer`:**

  | `type` | Control | `answer` |
  |---|---|---|
  | `radio` | One choice card per option | the option `value` |
  | `select` | A dropdown ("Select an option") | the option `value` |
  | `checkbox` | Choice cards under "Select all that apply." | the selected values joined with `,` (no spaces). `exclusive_value` disables the other options while it's picked, and vice versa |
  | `text` | A text area ("Type your answer here"), up to 2000 characters | the text |
  | `number` | A number field (placeholder "Enter a number"), plus one choice card per `options` entry (e.g. "I don't know") | a number, or the chosen option's string `value` |
  | `date` | A date field plus fallback option cards (e.g. "I don't remember") | `YYYY-MM-DD`, or the option `value` |
  | `bmi` | "Weight (kg)" (20–400) and "Height (cm)" (80–250) fields with a live "Your calculated BMI" panel | `{ "weight_kg": 68.5, "height_cm": 170 }` (see "BMI answers" below) |
  | `info` | `prompt` and `description` with a "Continue with assessment..." button | `"acknowledged"` |

  An untouched `optional` question sends `""`.
- **The BMI panel.** Call `POST /api/vitals/bmi-preview/` and show "Your calculated BMI",
  `bmi` with "kg/m²", `assessment.label`, `assessment.note` and `assessment.weight_action`.
  Before both fields are filled it reads "Enter your weight and height to see your BMI and
  category."; out of range it reads "Weight must be 20-400 kg and height 80-250 cm." The
  weight/height fields are pre-filled from the `weight_kg`/`height_cm` answer rows. Only the
  answer itself is saved (below); web doesn't call `.../bmi-metrics/`.
- **Emergency warning.** Some questions carry `emergency_on` (option values) and
  `emergency_text` in the config (today Oesophageal Cancer). Web shows `emergency_text` in a
  red alert as soon as a choice in `emergency_on` is picked, before Next is tapped, and keeps
  it up on later questions while any saved answer still matches; picking a different choice
  removes it. The patient can still carry on. **The app doesn't match choices itself:** when a
  choice is tapped on a question whose `emergency_on` isn't empty, call
  `POST .../emergency-preview/` (see "Emergency warnings while answering" later in this file)
  and show what it returns.
- **Options and prompts the API doesn't send.** The API only carries each
  question's static `options`/`prompt`. Web rewrites these, and
  mobile must do the same. Every rewrite is listed here:
  - Ebola `q6`, `q7`, `q8`, `q9a`: the "within the past 21 days" phrase
    depends on `q5`.
    - `no_symptoms` → "In the 21 days before today (the date of this
      assessment),".
    - Any other answer → "In the 21 days before your symptoms began,".
    - Unanswered → unchanged.
- **Fixed interstitials and banners** (copy in the same file):
  - **Prostate.** On reaching the first "International Prostate Symptom
    Score (IPSS)" question, an IPSS explainer with an answer-meaning table
    and "Continue".
  - **Mental health.** Before the first question of each "Over the last…"
    section: "Answering the next questions" plus an explainer and
    "Continue".
  - **"Sexual Health" section.** At its first question: "A few questions to
    help us understand your situation better" / "Your answers are
    confidential and help us provide more relevant guidance."
  - **Ebola `reason`.** "01 / Reason For Assessment", "Why are you
    checking for Ebola?", "Choose the main reason for starting this
    health check."
  - **Ebola `safety_precheck`.** A red "02 / Safety first", "Check for
    urgent warning signs.", "If there are severe symptoms, seek medical
    help immediately. Do not wait to finish this form." The description
    is hidden here.
  - **Ebola `q3`.** Once any of `bleeding_or_purple_marks`,
    `difficulty_breathing`, `seizures`, `confusion` or `severe_dizziness`
    is ticked, a red banner: "Serious breathing difficulty, seizures,
    major bleeding, confusion or collapse requires immediate medical
    assistance. Do not delay care to finish the questionnaire."

  The Ebola rewrites and banners only apply once Ebola is unpaused.

  The IPSS and Mental health interstitials only show when that question
  has no stored answer yet.

### BMI answers

A `"bmi"`-type question (key `bmi_calc`) takes the typed weight and height through
`POST .../answers/`. The server works out the BMI category and stores it:

```
POST /api/assessments/<slug>/session/<session_id>/answers/
Body: { "question_index": 2, "answer": { "weight_kg": 68.5, "height_cm": 170 } }
```

`weight_kg` must be 20–400 and `height_cm` 80–250, otherwise you get a `400`. The
values also appear as `weight_kg`/`height_cm` answer rows.

## 4. Payment gating and the auto-unlock seeding you must not duplicate

An `awaiting_payment` session unlocks into `in_progress` the moment its
category's `ModuleAccess` grant exists — see
[`payments-and-packages.md`](./payments-and-packages.md) for the actual
M-Pesa flow. The one thing to know here: **the moment unlock happens
(whether at session creation, or later via payment settlement), the
backend auto-fills `gender`/`age`/certain shared variables/prior-chapter
answers from the account's own profile** (at payment settlement too).

**Practical implication for mobile: after fetching/resuming a session that
just became `in_progress`, always `GET .../answers/` before rendering the
first question** — don't assume `current_index == 0` means "no answers
exist yet." If gender/age/etc. were already known, they're pre-answered
and `current_index` already reflects that. `sti-uti` doesn't use this loop at all: see
"Sexual & Urinary Health Check V15".

A session counts as already unlocked (no payment step) when any of these
hold (`get_or_create_session`'s `already_unlocked`):

- `is_test_account`.
- It's Ebola ("Public health screening") and `has_ebola_assessment_access`
  holds. Ebola is never sold on its own. It's free for an
  AfyaConnect-verified identity, or for any account that holds at least
  one active package. Without either, the session sits at
  `awaiting_payment` with no package that unlocks it, and `can-start`
  reports `ebola_access_required`. Web's message: "The Ebola health check
  comes free with any other My Wellness Health package, or with a
  verified national ID." Send the user to the packages page, not to an
  Ebola payment.
- The category has a live `ModuleAccess` grant.

`FREE_CATEGORIES` is currently empty.

## 5. Completion and risk scoring

```
GET /api/assessments/<slug>/session/<session_id>/score/
```

Only valid once a `RiskScore` row exists, i.e. the session is
`completed`. Otherwise you get `400 {"detail": "This session has not been
scored yet."}`. Returns (abridged to the fields
web uses):

```json
{
  "has_active_warning": false,
  "offer_facility_share": false,
  "offer_care_navigation": false,
  "result_display": {
    "kind": "generic",
    "severity": "good",
    "title": "Minimal depression", "body": "...",
    "metric": { "label": "...", "value": "..." },
    "nutrition_recommendation": null,
    "symptom_alerts_section": null,
    "screening_section": null,
    "cta_section": { "heading": "Recommended next steps", "subheading": "No payment now — a navigator will confirm details by phone.", "items": [ { "key": "consultation", "label": "..." } ] },
    "action_summary": null, "critical_notice": null, "important_notice": null,
    "card_color": null, "category_label": null,
    "recommendation_heading": null, "recommendation_body": null, "observations": [],
    "primary_cta_label": null, "secondary_cta_label": null,
    "show_report_card": false, "show_footer_tiles": false
  }
}
```

Also in the response, unused by web's result screens: `computed_at` (top level), and in
`result_display` `color` (`{accent, background, text}`; web picks its colours from
`severity` instead), `colour_emoji`, `colour_label`, `immediate_recommendation` and
`important_note`. `result_display.mental_result` (Anxiety, Depression and Stress) and
`result_display.sexual_health` (`sti-uti`) are `null` for every other assessment; see their
own sections. `presentation` is described below.

Field notes:

- `severity` is one of `good` / `attention` / `concern` / `urgent` /
  `neutral`. `neutral` is a plain acknowledgement, not a risk colour, e.g.
  the same-cancer exit (§2.2) or the Metabolic pregnancy exit. Web picks
  all result colours from `severity` itself (§5.1 has the palette).
- `title` can be `null`: `sti_uti` has none.
- `screening_section` (when non-null) is
  `{ heading, intro, message, bullets[], ctas[{key,label}], independence_note, due, status_code, interval, basis, method, description }`.
  On the shared layout, `due` only changes the content (a bookable
  "Book screening" chip and a "Your screening is due" greeting); the card
  looks the same either way. The Cancer and Metabolic pages (below) have
  no booking action on the screening card.
- `symptom_alerts_section` is
  `{ heading, intro, outro, alerts[{title, detail}] }`.
- `nutrition_recommendation` is `{ label, description }`.
- `cta_section.items` are `{key, label}`. Resolve each `key` against the
  config's `ctas` (§1) to book it.
- `offer_facility_share` (`ebola-screening` only): web shows "Help the
  receiving facility prepare safely" with a "Share with a facility" button
  that opens a navigator booking ("Ebola screening follow-up").
- `offer_care_navigation` (`endometriosis`/`endometriosis-dependent`
  only): web shows "Get help with your next care step", which opens a
  navigator booking ("Endometriosis care navigation"). On a
  `kind: "endometriosis"` result this box is left out, because the "Care &
  support" footer tile does the same job. Both flags are `false` for every
  other assessment.
- The server also computes the Cancer machine-readable
  output contract (`overall_colour`, `trigger_codes`, `screening_status`,
  `screening_recommendation`, `guideline_version`, …), but
  **the score response deliberately doesn't send them**: data
  minimisation for health data (asserted by `test_views`). Render
  `result_display`; never re-derive from these codes.

**Treat `result_display` as an opaque, pre-rendered content bundle — do
not re-derive any of its fields from raw answers client-side.** This is
explicit, deliberate backend design (in the backend's own words:
*"a second client (the mobile app) must never have to
re-implement this business logic or duplicate the document-mandated
copy"*). `kind` (`"sti_uti"` / `"tiered"` / `"generic"` / `"endometriosis"` / `"mental_result"`)
only tells you which of `result_display`'s optional fields are populated
for this particular result — every field not relevant to this `kind` is
simply `null`. `kind: "tiered"` covers both Cancer (4 tiers) and Metabolic
(hypertension/diabetes) results. Cancer's incomplete and same-cancer
exits, and Metabolic's incomplete and pregnancy exits, fall back to
`"generic"`.

**Which result screen web shows** (`https://staging.mywellnesshealth.co.ke/assessments/<slug>/complete`).
The screen loads the config, `POST .../session/` (with the same dependant
id, if any), `.../score/`, `can-start` and
`GET /api/care-navigation/referrals/mine/`. From the referrals it picks
the one whose `session` is this session. It also asks the device for its
location, for the facility finder below. A session still `in_progress`
goes back to `/start`.

- `presentation.layout` picks the page: `cancer` (§5.1), `metabolic` (§5.2), `mental`,
  `sexual_health`, or `shared` (below).

The score response's `presentation` holds the decisions for these pages:

```json
{
  "layout": "cancer",
  "being_handled_by_doctor": false,
  "referral_id": null,
  "primary_action": { "label": "Arrange clinical follow-up", "behaviour": "find_facility", "cta_key": "consultation" },
  "show_screening_card": true,
  "screening_status": { "label": "Your screening is due, Jane", "tone": "due" },
  "important_notice_heading": null,
  "show_report_card": true,
  "cta_actions": { "consultation": "find_facility" },
  "mental_safety_only": false,
  "partner_notification_offered": false,
  "partner_notification_pathway": null,
  "followup_offered": false,
  "primary_cta_action": null
}
```

- `being_handled_by_doctor`: the colour, symptom and screening cards are hidden
  (shared layout; Cancer switches to it). No referral card replaces them: result pages
  have none since 2026-11-10. The Metabolic page
  ignores it (§5.2).
- `referral_id`: the session's referral, or null.
- `primary_action`: null means no button. `behaviour` is `scroll_to_checklist` or `find_facility`.
- `screening_status.tone` is `due`, `upToDate`, `highrisk` or `neutral`, and sets the pill's
  colour.
- `important_notice_heading`: show this instead of `important_notice.heading`.
- `partner_notification_offered`: show the partner-notification action (`sti-uti` results
  only). `partner_notification_pathway` (`"sti"`, `"both"` or `null`) is what the partner
  request sends as `pathway` ("Notify a partner" below).
- `primary_cta_action` (`"find_facility"`, `"booking"` or `null`): where an older
  Endometriosis result's (`kind: "endometriosis"`) main button goes. `null` for every other
  result.

**Booking from a result** (see
[`bookings-and-consultations.md`](./bookings-and-consultations.md) §2, §3,
§6):

- `cta_actions[key]` is `find_facility` or `booking`.
- **`find_facility`** (any clinical follow-up or facility visit) opens the
  facility flow for this session. Picking a facility
  creates the referral (`POST /api/care-navigation/referrals/from-session/<session_id>/`)
  and its booking. The CTA `label` (with its " - {assessment}" suffix) is
  the fallback `service_label`. Nothing is added to the result screen
  afterwards: there is no referral or facility card on result pages
  (removed 2026-11-10). Tapping the same CTA again reopens the facility
  flow on its booking summary (`bookings-and-consultations.md` §6,
  "Already booked").
- **`booking`** (a navigator phone call) opens the booking dialog prefilled from the resolved
  config CTA: `assessment_slug`, `session_id`, `service_type`, the item's
  `label` as `service_label`, `price_kes` and `description`. For `sti-uti`
  the dialog hides the facility field.

**The shared layout**, top to bottom (each part only when its data is
present). A back link at the top reads "Dashboard".

- **"Thank you!" header** (not for Cancer or Reproductive health): "Your
  {title} questionnaire is complete." and, if set, a "Reference" box with
  `reference_number`.
- **Ebola facility-share box** (`ebola-screening` + `offer_facility_share`).
  "Help the receiving facility prepare safely" / "Sharing this screening
  with a facility ahead of your visit lets their team prepare appropriate
  precautions before you arrive. This is optional and confidential -- you
  will be asked to confirm by SMS before anything is shared." The "Share
  with a facility" button opens a `navigator` booking: "Ebola screening
  follow-up", "A navigator will help coordinate safe evaluation at a
  facility near you."
- **Endometriosis care-navigation box** (`offer_care_navigation`, not on
  `kind: "endometriosis"`). "Get help with your next care step" / "You
  told us that something is making care difficult, or asked for support --
  we can help you identify the next step and suitable services." The "Talk
  to a care navigator" button opens a `navigator` booking: "Endometriosis
  care navigation", "A navigator will help you with your next care step."
- **`kind: "endometriosis"` card.** Coloured from `card_color` (`soft`
  background, `border`, `accent` for `category_label`, `button` /
  `button_text` for the primary button). It shows "Your Result", `title`,
  `category_label` and `body`.
  - "Next step":
    - `primary_cta_label` goes where `presentation.primary_cta_action` says.
      `find_facility` opens the facility flow for this session with
      `primary_cta_label` as the fallback `service_label` (map-pin icon).
      `booking` opens a `navigator` booking with that label and "A navigator
      will help you with your next care step." (calendar icon).
    - `secondary_cta_label` links to the Endometriosis help screen
      (`learn-more?tab=help`).
  - Then a "Personalised recommendation" card: `recommendation_heading`,
    `recommendation_body`, and `observations` under "What we noticed".
- **`kind: "generic"` / `"sti_uti"` card.** "Your result", `title` (if any)
  with a severity dot, then `body` (keep its line breaks).
  - `metric` as "{label}: **{value}**" (generic only; `sti_uti`'s `body`
    already includes it).
  - `nutrition_recommendation` under "Nutrition Recommendation".
  - Colours by `severity`: green, amber, orange, red. `neutral` uses the
    plain card colours.
- **`symptom_alerts_section`.** `heading` (with a warning icon), `intro`,
  each alert's `title`/`detail`, `outro`.
- **`cta_section`.** `heading`, `subheading`, then one row per item whose
  `key` resolves. Each row has the item `label`, the CTA `description`,
  "Ksh {price_kes}" when set, and a "Book" button.
- **`screening_section`.** "Screening Recommendation", then a greeting
  when the profile has a first name: "Your screening is due, {name}."
  (`due`) or "Your routine screening plan, {name}." (not due). Then
  `message` ?? `intro` ?? "Based on your age and responses, we
  recommend:".
  - **Due:** the `bullets` joined with " and " form one tappable chip.
    It books the first `ctas` entry whose config CTA has
    `service_type: "screening"`, labelled "Book screening". With no
    bullets, a plain "Book screening" button does the same. Any
    non-screening `ctas` get their own button with the item `label`.
  - **Not due:** one non-tappable chip per bullet.
- **Referral card**, if this session has a referral.
- **`cervical-cancer` only** (when not tiered): a static "HPV & the HPV
  vaccine in Kenya" card.
- **Report card**, only when `presentation.show_report_card` is true. "Keep Your Report" / "Save, email or share your assessment
  report." Three buttons:
  - "Download my report" (§6).
  - "Email the report" (the "Email me this report" dialog, §6).
  - "Share with my doctor" (the "Share with your healthcare provider"
    dialog).

  Under them: "🔒 For your privacy, this PDF is password-protected — the
  password hint appears after downloading." and "You can also share the
  report with your healthcare provider to support further discussion,
  clinical review and appropriate care."
- **`kind: "endometriosis"` with `show_footer_tiles`.** A "Learn about
  endometriosis" tile (→ the Learn More page) and a "Care & support" tile
  (the same navigator booking as the care-navigation box).
- **`sti-uti` sessions finished before V15, fallback only.** These normally
  get `presentation.layout: "sexual_health"` and their own page ("Sexual &
  Urinary Health result (sessions finished before V15)" below). Only when
  `result_display.sexual_health` is `null` does web fall back to these two
  buttons here:
  - "Notify a partner anonymously", when `presentation.partner_notification_offered`
    is true (true for an STI pathway here; see "Notify a partner" below).
  - "Start the 7–14 day follow-up review", always, which opens
    `/assessments/sti-uti-followup/start`.
- **"Retake this assessment"**, only when `can-start.allowed` (§2).
- **"Back to Dashboard"** and **"Other Assessments"** (→ `/assessments`).

**Notify a partner** (`sti-uti` sessions finished before V15):

```
POST /api/push/partner-notifications/   { "pathway": "sti" | "both", "message": "<≤500 chars, optional>" }
→ 201 { "id", "token", "pathway", "message", "created_at", "expires_at" }
```

- `pathway` is `presentation.partner_notification_pathway` (web sends `"sti"` if it's ever
  `null`).
- The dialog is titled "Notify a partner anonymously": "Share a
  confidential link with a recent partner so they can also get checked.
  Your identity is not shared."
- It has an "Optional personal note (they will see this — no names
  recommended)" field and "The page they open will not reveal who sent
  the link. Links expire after 60 days.", then "Generate anonymous link".
- The link is the **web** page `https://<web app host>/p/<token>`, shown
  under "Your link".
- Share buttons: "Copy link", "WhatsApp" (`https://wa.me/?text=…`), "SMS"
  and "Email". Each sends "I'd like you to see this confidential health
  notice from My Wellness Health: <link>". The email subject is "A
  confidential health notice".
- Then "You can generate one link per partner. Links expire after 60
  days." and "Create another link".
- Web has no screen that lists or revokes these links.

**Retake.** "Retake this assessment" calls
`POST .../session/ { "retake": true, …same dependant id }`. It opens the
intro if the new session is `awaiting_payment`/`awaiting_call`, otherwise
`/start`. A failure shows the error `detail`.

**2026-10-28/29: Cancer `kind: "tiered"` results got a full on-screen
redesign on web to match a new reference design.** See it on staging by
finishing any cancer check (https://staging.mywellnesshealth.co.ke/assessments/cancer). This added fields to
both `ResultDisplay` and `ScreeningSection`. Metabolic (`hypertension`,
`diabetes`) got its own redesign on 2026-11-02 using the same fields — see
§5.2.

New top-level `ResultDisplay` fields (Cancer and Metabolic tiered results
only, `null` for every other `kind`/category):
- `action_summary`: `{ "title": string, "items": string[], "intro": string | null }`.
  On Cancer: a fixed, per-tier 3-item checklist ("How to stay on track" /
  "What you can focus on" / "Your recommended next steps" / "What to do
  now"), shown under the result card's body text; `intro` is always
  `null`. On Metabolic: see §5.2.
- `critical_notice`: `{ "heading": string, "body": string } | null` —
  only non-null on a Red/urgent result; a fixed "Do not wait for routine
  screening" alert box.
- `important_notice`: `{ "heading": string, "body": string }` — always
  set on a Cancer or Metabolic tiered result, `null` otherwise. On Cancer it
  branches on tier + the screening recommendation's own `status_code`
  (see below). Show `presentation.important_notice_heading`, which already includes the
  first name where it applies.

New fields on `screening_section`. They're populated for Cancer and
Metabolic tiered results; generic screening sections leave them `null`.
On a Cancer result the whole section is `null` in these cases (Metabolic:
see §5.2):

- No recommendation for this result.
- A `not_applicable` or `not_routinely_due` status.
- **Any Red/urgent result**, even when the underlying recommendation
  exists, Oesophageal Cancer included. This matches the new design's own
  "screening hidden entirely on red" choice and the Smart Referral guides.
  Oesophageal Cancer (V2.12) has a section on every other colour, with
  `due: false`, no booking actions and its clinical navigation advice in
  `description`. On Red its advice ("Emergency evaluation is needed…" or
  "Your symptoms require clinical assessment…") is the `critical_notice`
  `body` instead.

The fields:
- `status_code`: the status behind `presentation.screening_status`. Show that label and tone.
- `interval`: human-readable cadence string (`"Every year"`,
  `"Individualised by a healthcare professional"`, …) or `null`.
- `basis`: the "Based on" fact, e.g. `"Age 42 · No high-risk factors
  reported"` — deliberately never names the *specific* high-risk trigger
  (BRCA/biopsy/family history/etc.) even when `status_code` is
  `"highrisk"`, per the underlying screening engine's own "never states
  why" rule.
- `method`: the test/pathway name alone, with no interval folded in (e.g.
  `"Clinical Breast Examination + Mammogram"`) — distinct from `bullets`,
  which still carries the interval folded into its own prose for the
  shared layout.
- `description`: an optional explanatory sentence. On Cancer it's
  populated only for the `"highrisk"`/`"neutral"` status codes; on
  Metabolic it's always set.
- For an up-to-date screening, the section is `heading: "Well done!"` with
  `status_code` falling back to `"upToDate"`, `due: false`, and no
  bullets/CTAs. Any other state is `heading: "Screening Recommendation"`.
  Tiers 2/3 never carry a `consultation` CTA here, because it's already in
  `cta_section`.

### 5.1 The Cancer result page

**What the web Cancer result page shows** (mirror
this):

- **Colours.** The page uses the reference design's own palette per
  `severity`:

  | `severity` | Name | Accent | Fill | Border |
  |---|---|---|---|---|
  | `good` | Green | `#158370` | `#edf8f3` | `#cce9dc` |
  | `attention` | Yellow | `#b47c12` | `#fff8e9` | `#f4dfae` |
  | `concern` | Orange | `#c46e2b` | `#fff5eb` | `#f4dac4` |
  | `urgent` | Red | `#b84140` | `#fff1ef` | `#f3d6d2` |

- **Back link** "Dashboard" at the top.
- **Result card**, in this order:
  - "Your assessment result" label and a "{Green|Yellow|Orange|Red}
    result" pill.
  - `title` as the heading, then `body`.
  - `critical_notice` as a red warning box (`heading` in bold, then
    `body`), if present.
  - `action_summary`: `title`, then `items` as a ticked checklist.
  - One button from `presentation.primary_action`, when it isn't null. It's teal (`#095a5d`)
    on Orange and Red. Yellow has no button.
- **No "Important to know" card.** Cancer results don't have one (since
  2026-11-14): `important_notice` and `presentation.important_notice_heading`
  are always null here. Don't show the card, even for results saved earlier.
- **Screening card**, only when `presentation.show_screening_card` is true:
  - Kicker "{short_title} screening", then the heading "Your screening
    recommendation".
  - A status pill from `presentation.screening_status`.
  - `method` as a sub-heading, then `description`.
  - A two-cell fact grid, shown if either value exists: "Recommended
    interval" (`interval`, or "To be confirmed") and "Based on" (`basis`,
    or "Your assessment answers").
- **Report card:** kicker "Keep your report", heading "Your health
  report", text "Download your personalised assessment report to keep or bring to your healthcare appointment.", and three buttons (the
  site's one report card, §6):
  - "Download Report" ("Preparing…" while it runs; §6).
  - "Email": the "Email me this report" dialog, prefilled from
    `email-prefill`.
  - "Share": the "Share with your healthcare provider" dialog, the same
    email endpoint with an empty field.
- **Below the cards:**
  - "Retake this assessment", only when `can-start.allowed` (§2). Otherwise,
    when `can-start.next_eligible_at` is set: "You can retake this assessment
    from {date}." with the date written like "9 November 2026".
  - Footer nav: "Back to dashboard" and "Other assessments" →
    `/assessments`.
  - The fixed line "My Wellness Health · This assessment result is not a
    diagnosis or a validated clinical decision. Please discuss your result
    and screening with a qualified healthcare professional."
- **Once a doctor is handling the referral** (§5), Cancer uses the shared
  layout instead. With the colour cards hidden, that leaves the referral
  card, the report card, Retake and the two navigation buttons. Cancer
  never gets the "Thank you!" header.
- **Not shown in this view:**
  - `symptom_alerts_section`, which is non-null on a Red result with
    reported symptoms.
  - `nutrition_recommendation`.
  - The screening section's `heading`/`message`/`bullets`/`ctas`/`independence_note`.
  - `cta_section`'s own labels.

  These are used by the shared layout and the PDF. Hiding the Red symptom
  list is web's current choice; check with product before dropping it on
  mobile too.

### 5.2 The Metabolic result page (`hypertension`, `diabetes`)

Web rebuilt both Metabolic result screens on 2026-11-02 from one shared
reference design
(`MWH_{Hypertension,Diabetes}_Assessment_Results_No_View_Recommendations`).
Web shows this redesigned page when
**all** of these hold:

- the slug is `hypertension` or `diabetes`;
- `kind == "tiered"` (i.e. a real colour result — incomplete and the
  pregnancy exit come back `generic` and use the shared layout);
- `title` is non-null (the backend sets it for exactly these two slugs,
  `result_display.METABOLIC_RESULT_PAGE_SLUGS`);
- `presentation.layout == "metabolic"`. Unlike Cancer, this doesn't change
  once a doctor is handling the referral: Metabolic keeps this page even
  when `presentation.being_handled_by_doctor` is true.

**Render only what's listed here.** Everything this section doesn't
mention is ignored by web on this screen (see "Not shown" at the end). The
page reuses the Cancer page's card styles.

**Colours.** Same per-`severity` palette as the Cancer page (§5.1 table).
Diabetes doesn't return `urgent` today (its engine's Red branch exists but
nothing currently triggers it); render it the same way as hypertension's
if it ever does.

**What the backend sends for these two slugs:**

| Field | Value |
|---|---|
| `title` | Per colour: "Right Track" / "A Few Areas Need Attention" / "Clinical Follow-Up Needed" / "Urgent Evaluation Needed" |
| `body` | Per-colour description; Yellow's varies with whether risk factors were found and whether screening is due |
| `action_summary` | Always set — see the result card below |
| `critical_notice` | Red only |
| `important_notice` | Always set |
| `screening_section.status_code` | `due` / `upToDate` / `carePlan` / `unconfirmed` (both), plus `neutral` (diabetes, not eligible for routine testing) |
| `screening_section.method`, `.interval`, `.basis`, `.description` | Always set when the section exists |

**Page order:** back link "Dashboard" → result card → "Important to know" →
screening card → report card → Retake → footer nav → disclaimer. There is no
referral card on this page.

- **Result card:**
  - "Your assessment result" label and a "{Green|Yellow|Orange|Red}
    result" pill.
  - `title` as the heading, then `body`.
  - `critical_notice`, if present: a red warning box with `heading` in
    bold and `body` on the line below it.
  - `action_summary`: `title` as a small bold heading, then:
    - **If `intro` is non-null** (only ever on Yellow): `intro` ("You
      reported:") in bold, then `items` as a plain bulleted list with amber
      (`#ac7a1c`) bullet markers.
    - **Otherwise:** one row per item, each with a small rounded badge
      showing a per-colour glyph — Green a tick (badge `#eaf4f1`, glyph
      `#087066`), Yellow a clock (`#fff8e9` / `#ac7a1c`), Orange an
      info "i" in a circle (`#fff0e1` / `#b6622a`), Red an exclamation mark
      (`#ffefed` / `#b84140`).
    - Green's `items` is empty: only the title "Continue a healthy
      lifestyle." shows.
  - One button from `presentation.primary_action`, when it isn't null (teal, `#095a5d`). It
    opens the facility flow, with `primary_action.label` (e.g. "Clinical follow-up
    needed") as the fallback `service_label`.
  - The button stays the same once booked (no "Booked at …" text). Tapping it
    then opens the facility booking screen on its summary step for that booking
    ([`bookings-and-consultations.md`](./bookings-and-consultations.md),
    "Already booked").
- **"Important to know" card:** "Important to know" tag, then
  `important_notice.heading` and `.body`, as sent. No first-name
  substitution and no tick badge on this page (unlike Cancer's
  "Congratulations!").
- **Screening card**, only when `presentation.show_screening_card` is true:
  - Kicker "Blood pressure screening" (hypertension) or "Diabetes
    screening" (diabetes), then the heading "Your screening
    recommendation".
  - A status pill from `presentation.screening_status`.
  - `method` as a sub-heading (fallback "Confirm your screening needs"),
    then `description` if present.
  - The two-cell fact grid, **always shown**: "Recommended interval"
    (`interval`, or "To be confirmed") and "Based on" (`basis`, or "Your
    assessment answers").
  - The fixed note "Screening guidance is generated separately from your
    assessment result."
  - No booking action.
- **Report card:** kicker "Keep your report", heading "Your health
  report", text "Download your personalised assessment report to keep or bring to your healthcare appointment.", and three
  buttons (the site's one report card, §6): "Download Report" ("Preparing…" while it
  runs; §6), "Email" (prefilled from `email-prefill`) and "Share" (same
  email endpoint, blank field for the provider's address).
- **Below the cards:**
  - "Retake this assessment", only when `can-start.allowed` (§2).
  - Footer nav: "Back to dashboard" and "Other assessments" →
    `/assessments`.
  - The fixed two-line disclaimer: "My Wellness Health · This
    self-reported health assessment does not diagnose disease or establish
    control of an existing condition. Screening and referrals must follow
    the approved assessment rules and healthcare-professional guidance."
    then "Standard Wellness & Clinical Advocacy Ltd ·
    info@mywellnesshealth.co.ke · www.mywellnesshealth.co.ke · 0706349849".
- **Not shown on this page** (still in the response — ignore them here):
  - `symptom_alerts_section` (Red's symptoms already appear in
    `action_summary` and `critical_notice`).
  - `nutrition_recommendation`.
  - The screening section's `heading`, `intro`, `message`, `bullets`,
    `ctas`, `due` and `independence_note`.
  - `cta_section`'s own `heading`/`subheading`/`label`s — only its first
    item's `key` is used, to book.
  - `show_report_card`, `show_footer_tiles` and every endometriosis-only
    field.
- **Not on the page at all** (in the reference file, deliberately left
  out on web): the brand header, the "{Condition} health check" title
  block and patient line, the developer "Preview assessment results"
  switcher, and the reference's browser-print report — Download always
  uses the real password-protected PDF (§6).

## 6. PDF report

**One report design everywhere.** Every place that offers a report uses the same card: a
document icon in a tinted square, "KEEP YOUR REPORT", "Your health report", one line of text,
then equal buttons "Download Report", "Email" and "Share" ("Share" emails it to a healthcare
provider the person names). It is the same on every result page, each health-check card, the
Blood Pressure and Blood Sugar pages ("Download your readings report…") and the Period & Pain
Tracker ("My period & pain report"). See any result page on staging, e.g.
https://staging.mywellnesshealth.co.ke/assessments/breast-cancer/complete.

```
POST /api/assessments/<slug>/session/<session_id>/report/
GET  /api/assessments/<slug>/session/<session_id>/report/email-prefill/
POST /api/assessments/<slug>/session/<session_id>/report/email/     { "email": "..." }
```

Web offers these from two places:

- **The result screens' report card** (§5), when `presentation.show_report_card` is true.
- **Each completed health-check card** (§7). This one has download and
  "email me" only, no share.

`POST .../report/` (no body) returns the **raw PDF bytes** directly as the
response body (`Content-Type: application/pdf`), not JSON.

- **Filename.** Read `Content-Disposition` and use the name it gives;
  don't build one. The five cancer checks, hypertension and diabetes use
  `MWH_<Type>_Report_<YYYY-MM-DD>_<reference_number or session id>.pdf`.
  `<Type>` is e.g. `Breast_Cancer`, `Hypertension` or `Diabetes`, and the
  date is the day the check was completed (Nairobi time), not the day it
  was downloaded. Every other assessment uses
  `<slug>-report-<reference_number or session id>.pdf`.
- **Password hint.** The custom header `X-Pdf-Password-Hint` carries one
  of three exact strings:
  - `"last 4 digits of your registered phone number"`
  - `"last 4 characters of your member code"`
  - `"default code provided with your account"`

  Web shows a "PDF downloaded" toast: "This report is password-protected.
  Open it with the <hint>." A failure toasts the error `detail` ("Could
  not download the report" as a fallback).
- **The password itself is never sent in any response.** The PDF is
  encrypted (`PdfWriter.encrypt`) with the last 4 digits of the user's
  own registered phone (digits only). If that isn't usable, it falls back
  to the last 4 alphanumeric characters of their member code, upper-cased.
  If neither is usable, it's a fixed `"0000"`. Mobile must show the same
  hint text and never compute or show the real password proactively. The
  user is expected to already know their own phone number.
- **Errors.** `400` "Please complete the cancer-history screening first."
  / "Please complete payment to generate your report." / "This session has
  not been scored yet." (also for `awaiting_call`).
- **Layout.** The PDF varies by assessment: STI/UTI, STI/UTI follow-up,
  Endometriosis, Mental health and the cancer/hypertension/diabetes checks
  each have their own, and everything else uses a generic one. The
  cancer, hypertension and diabetes reports share one design on A4 pages,
  with the brand header and footer. Their Report Date is always the completion date, so
  downloading the same report again gives the same document. Mobile only
  downloads and opens the PDF; it never rebuilds the report's contents.

The server also sends the report by itself the moment a session is
completed, so the app doesn't need to trigger anything. It's emailed to the
account's address whenever there is one, whatever the notification
settings. It's also sent on WhatsApp when the account has a linked chat
active in the last 24 hours. Sexual & urinary reports are never sent on
WhatsApp. A report the WhatsApp bot already sent there isn't sent again.

`.../report/email/` sends the identical PDF as a real email attachment to
a client-confirmed address. Web has two dialogs on the same endpoint:

- **"Email me this report"** ("We'll send the password-protected PDF to
  this address."). The "Email address" field (placeholder
  `you@example.com`) is pre-filled from `.../report/email-prefill/`. That
  returns `{"email": null}` if the account has no usable email on file;
  then leave the field blank for the user to fill in. A failed prefill
  call also just leaves it blank.
- **"Share with your healthcare provider"** ("We'll send the
  password-protected PDF to your provider's email address."). A blank
  "Your provider's email address" field (placeholder `doctor@clinic.com`).
  Any well-formed address is accepted.

Both dialogs have a "Send report" button ("Sending…" while it runs).

- **Success means queued, not sent.** The server checks the report can be
  built, then queues the build and send on Celery
  (`send_report_email_task`) and returns `200 {"detail": "Report
  emailed."}`. Web's toast: "Report emailed to {address}" / "Check your
  inbox (and spam folder) in a few minutes." Delivery failures are retried
  server-side and never come back to the client.
- **Throttled.** The limit is 10 per hour per user (`report_email` scope),
  and going over it returns `429`.


## 7. Health checks & follow-up (the dashboard's "My Health Checks & Follow-Up")

One card per assessment the user has touched, plus a "not started" card for
each untouched family. Every clinical value on a card (outcome colour/label,
screening card) is read from the same `result_display` the result screen
uses (§5) — render it, never derive it. On staging it's the "My Health Checks & Follow-Up"
section of https://staging.mywellnesshealth.co.ke/dashboard.

```
GET /api/assessments/health-checks/        → HealthCheckCard[]
PUT /api/assessments/health-checks/<session_id>/visit/   → 204
PUT /api/assessments/health-checks/<session_id>/steps/   → 204
```

```json
// one HealthCheckCard
{
  "id": "<session uuid, or 'assessment:breast-cancer' for a not-started card>",
  "family": "cancer" | "metabolic" | "women" | "mental" | "ebola",
  "name": "Breast cancer",
  "subtitle": "Cancer",
  "assessment_slug": "breast-cancer",
  "session_id": "<uuid>" | null,
  "status": "not_started" | "in_progress" | "awaiting_call" | "completed",
  "progress": 0-100,
  "outcome": { "colour": "green"|"yellow"|"orange"|"red"|"neutral", "label": "...", "description": "..." } | null,
  "screening": { "heading": "...", "summary": "...", "detail": "...", "note": "...", "due": true } | null,
  "facility": { "recommended": true, "priority": "routine"|"urgent", "referral_id": "<uuid>"|null } | null,
  "visit": { "facility": "...", "date": "2026-10-27", "advice": "...", "next_review_date": null } | null,
  "followup_steps": [ { "key": "review_guidance", "label": "Review your personalised recommendations", "done": false } ],
  "report_available": true,
  "needs_visit_followup": false,
  "next_steps_text": "..." | null,
  "whatsapp_continue_url": "https://wa.me/...?text=Continue%20my%20..." | null
}
```

`needs_visit_followup` is true when `facility` is set and no visit is recorded yet.
`next_steps_text` is the "Recommended next steps" wording, set on a completed card with an
`outcome`, otherwise `null`. `"neutral"` is the colour of Anxiety, Depression and Stress cards
(see their results section).

Rules worth knowing:

- **Scope:** the user's own sessions only (no dependant/assisted/child
  sessions), latest session per slug. Only these slugs count:
  - Cancer: the 5 cancers.
  - Metabolic: `hypertension`, `diabetes`.
  - Women: `endometriosis`.
  - Mental: `phq9`, `gad7`, `stress`.
  - Ebola: `ebola-screening`.

  No `-followup`/`-dependent`/`-assisted`/`-child` variant counts. Sexual &
  urinary and Workplace wellbeing never appear. Cards are ordered by
  family as listed; within a family, started assessments come first (newest
  first), then the not-started ones. No not-started card for an assessment
  excluding the user's gender, none in Cancer when
  `profile.cancer_diagnosed` is true, and none for Ebola while it's paused.
- **Web hides every `family == "ebola"` card.** The dashboard drops them before
  anything else, so the notices, the empty-list check and the footer counts all leave
  Ebola out. Ebola has its own public-health card on the dashboard instead, and the
  Ebola assessment is currently paused. Mobile must drop them the same way.
- **`name`** is the assessment's own `short_title`: "Breast cancer",
  "Hypertension", "Depression", "General Anxiety Disorder", "Stress" and so on.
- **`subtitle`** is the family: "Cancer", "Metabolic Conditions", "Women’s
  Health" (curly apostrophe), "Mental Wellbeing", "Ebola".
- **`status: "not_started"` can still carry a `session_id`/`assessment_slug`.**
  A session at `needs_pre_screening`/`awaiting_payment` reports as
  `not_started`. An assessment with no session at all gets an
  `id: "assessment:<slug>"` card with a null `session_id`. `progress` is
  `completion_pct`, or 100 once completed.
- **`outcome`** takes its colour from the score's `overall_colour` when
  that's one of the 4 colours. Otherwise it maps `result_display.severity`:
  `good`→green, `attention`→yellow, `concern`→orange, `urgent`→red, and
  `neutral`→none. `label` is `colour_label` or `title`, and `description`
  is `body`.
- **`outcome: null` on a completed card** means there's no colour result
  to show. That's either because the session was never scored, or
  because its result is `neutral` (e.g. the same-cancer exit or the
  Metabolic pregnancy exit). Web shows "Result pending" ("Your health
  check has been completed and its result is still being prepared. Check
  back shortly or open your result page.") and nothing else; never invent
  a colour. Such a card also has `facility: null` and no follow-up steps.
  `report_available` can still be `true`, but web shows no report panel
  on it.
- **`screening`** is built from `result_display.screening_section`:
  - `summary` = `method`, or else `message`. Since 2026-11-02 Metabolic
    sections carry a `method` too, so a hypertension/diabetes card reads
    e.g. "Blood pressure measurement" with `description` as its detail.
  - `detail` = `description`, or else `intro`.
  - `note` = `independence_note`.

  - `heading` = the section's `heading`, or "Screening recommendation".

  It's `null` whenever that section is `null` (e.g. any Red Cancer
  result) or has neither `method` nor `message`.
- **`facility`** is set when there's a non-dismissed assessment referral,
  or when `severity` is `concern`/`urgent`, or when a mental result's
  `safety` is `follow_up`/`immediate`, and only when there's an `outcome`.
  `priority` is `"urgent"` for `urgent`, or for a mental `immediate`.
- **Where each card leads (web):** every card has an `assessment_slug`, not-started ones
  included. `in_progress` → `/assessments/<slug>/start`;
  otherwise → `/assessments/<slug>` (intro/paywall). A completed card's
  links open the result screen. "Start/Continue via WhatsApp" opens the card's
  `whatsapp_continue_url` when it isn't null (the bot resumes that check where it was left;
  see "Carrying an assessment between the app, the website and WhatsApp"). Otherwise it opens
  `https://wa.me/254706349849?text=Hello%20My%20Wellness%20Health.%20I%20would%20like%20to%20continue%20a%20health%20assessment.`,
  a chat with the team, not a resumed session.
- **Record a visit.** Web only offers this on a card with `facility` set:
  "I have visited a healthcare facility", or "Edit healthcare visit" once
  recorded. `PUT …/visit/` with
  `{ "facility": "≤150 chars", "date": "YYYY-MM-DD", "advice": "≤800 chars", "next_review_date": "YYYY-MM-DD"|null, "confirmed": true }`.
  `confirmed` must be `true` (the "I confirm I attended" tick); the date
  can't be in the future; `next_review_date` can't be before it. Only for
  the user's own **completed** sessions — anything else is `404`/`400`.
  Recording a visit never changes the outcome or the referral.
  - **The form** is "Record healthcare visit" / "Record attendance only
    after you have visited a healthcare facility." Its fields:
    - "Facility visited" (placeholder "Hospital or clinic", required).
    - "Date attended" (required, not after today).
    - "Advice received (optional)".
    - "Next review date (optional)" (not before the visit date).
    - The required tick "I confirm I attended this healthcare visit."

    Then "Cancel" and "Save visit" ("Saving…"). On success it toasts
    "Healthcare visit saved". A failure shows the error message under the
    form: `detail` for the date rules and a non-completed session, but a
    field error (`{"confirmed": ["Please confirm you attended this
    healthcare visit."]}`, or per field for a bad `facility`/`date`) for
    validation. When editing, the fields are pre-filled from `visit`, but the
    tick starts unticked.
- **Follow-up checklist** ("Follow-up plan"): `PUT …/steps/` with
  `{ "step": "<key>", "done": true|false }`.
  Step keys are stable; labels may change. Ticks are the patient's own
  progress notes, not medical clearance. The steps are
  (`health_checks.build_followup_steps`):
  - Always: `review_guidance`.
  - When `screening.due`: `arrange_screening`.
  - When a facility is recommended: `attend_facility`,
    `complete_investigations`, `attend_review`.

  An unknown key returns `400 "Unknown follow-up step."`. Web ticks the box
  straight away, then re-fetches the list. A failure reverts the tick and
  toasts "Couldn't save that step. Please try again."

**What the dashboard section shows**.
Nothing at all when the list is empty.

- **Header.** "My Health Checks & Follow-Up" / "Your progress, results and
  next steps".
- **Unfinished notice**, when any card is `in_progress` or
  `awaiting_call`. "{n} unfinished assessment(s)" / "Pick up where you
  left off, on the web app or through WhatsApp." Its "Continue my
  assessments" button expands and scrolls to the first such card.
- **Visit notice**, when any card has `needs_visit_followup: true`. "{n} completed health check(s) need(s) visit
  follow-up" / "Follow the urgency and facility guidance from your
  completed assessment. A recorded visit is tracked separately from the
  original assessment result."
- **One collapsible card per entry.** Each shows `name`, `subtitle` and a
  progress ring (`progress`%, or a tick at 100). Expanded, it adds "Your
  assessment progress" with a bar.
  - **Not started / `in_progress` / `awaiting_call`.** The state line reads
    "Not started", "Assessment in progress" or "A care navigator will
    contact you". The expanded text:
    - `awaiting_call`: "Your health check is unlocked. A member of our
      care team will call you to help you complete it."
    - `in_progress`: "Complete your health check to receive guidance
      about symptoms and recommended care."
    - Not started: "Complete your health check to receive personalised
      next-step guidance." (Ebola: "Complete your check to receive
      appropriate exposure and symptom guidance. If you already have
      concerning symptoms or possible exposure, contact the public health
      team promptly.")

    Then "{Start|Continue} on Web App" (where it leads is below) and
    "{Start|Continue} via WhatsApp", with "The web app and WhatsApp both reopen
    your saved health check where you left off." when the card has a
    `whatsapp_continue_url`, otherwise "The web app reopens your saved health
    check. WhatsApp opens a chat with our team, who can help you continue."
    "Continue" is for `in_progress`/`awaiting_call`. The WhatsApp button looks the
    same everywhere it appears (green gradient, WhatsApp logo, "Continue via
    WhatsApp"), including under an assessment's questions.
  - **Completed.** It reads "Assessment Completed" and expands to:
    1. "YOUR ORIGINAL ASSESSMENT RESULT": `outcome.label` and
       `outcome.description` (fallback "Review your personalised
       assessment report and next-step guidance."), coloured by
       `outcome.colour`. Or the "Result pending" panel (above). The title
       has a tick icon for `green` (and for `neutral` with no `facility`),
       otherwise an alert icon.
    2. With `facility`:
       - A "Visit a healthcare facility" button (urgent styling for
         `priority: "urgent"`). It opens the facility flow for this
         `session_id` (§5 "Booking from a result"), labelled "Visit a
         healthcare facility", with a "Back to dashboard" link back.
       - "Visit Completed" with Facility, Date attended, Advice received
         and Next review, or "Healthcare visit not yet confirmed".
       - The visit button and form (above).
    3. With `screening`: "SCREENING RECOMMENDATION", `heading`, `detail`,
       `summary`, `note` (fallback "Screening eligibility is determined
       independently of result colour."), and "View my screening
       guidance" (→ the result screen).
    4. "Recommended next steps", with `next_steps_text`.
    5. "Follow-up plan" ("{done} / {total} steps", "Track what has been
       done after the assessment. Checked items do not constitute medical
       clearance."), with one tick box per `followup_steps` entry.
    6. With `report_available`: "Keep your health-check report", with
       "Download report" ("Downloading…") and "Email report". Email opens
       an inline "Email address" form, prefilled from `email-prefill`,
       with "Cancel" / "Send report". These use §6's endpoints with the
       card's `assessment_slug`/`session_id`.
    7. Ebola only (never shown on web today, since Ebola cards are hidden):
       "Public-health follow-up" / "Attendance at a healthcare
       facility is not proof of Ebola clearance or completion of required
       public-health monitoring."
    8. "The assessment outcome, screening eligibility and referral
       attendance are three separate records. No result colour changes
       simply because a visit was recorded."
- **Footer.** "{completed} completed · {in_progress + awaiting_call} in
  progress · {not_started} not started", and "Result colours and
  screening recommendations come from your completed health checks. A
  result is not a diagnosis."

## 8. Cancer journeys (mirror web)

Web rebuilt both Cancer journeys on 2026-10-30. The endpoints are the ones
already documented; this is the order to call them in.

**Diagnosed (free, never paid):** the Cancer hub's "Already diagnosed?
Free Follow-Up" button (or "View My Follow-Up Guidance" once diagnosed),
which opens `/wellness-packages?journey=diagnosed` → "Your Cancer History"
(type from `GET /api/assessments/cancer-pre-screening-content/`'s
`gate.type_choices`, free text when `other`, year 1900–this year) →
`PATCH /api/auth/cancer-diagnosis/` with `cancer_diagnosed: true` → "Your
Follow-Up Guidance" (opt-in: `education_materials: true` on the same
endpoint) → "Other Health Assessments". From then on hide Cancer from
every package list, and the Cancer hub shows only "Your cancer follow-up
guidance".

**Paying:**

1. "Choose This Package" on anything that includes Cancer (Cancer alone, a
   combo containing it, All-in-One, a custom build with it) when the
   quote returns `requires_cancer_declaration: true` → "Before you continue":
   "Have you ever been diagnosed with cancer?". "No" →
   `PATCH /api/auth/cancer-diagnosis/ { "cancer_diagnosed": false }`, then
   review/payment. "Yes" → the diagnosed journey above.
2. After payment confirms (see
   [`payments-and-packages.md`](./payments-and-packages.md) §2), open the
   **Cancer hub** (`/assessments/cancer`, see "Hub and Learn More
   screens"): its "Start health check" links now open the checks.
   - Each check card shows "{name} Cancer" and a fixed line:

     | Card | Line |
     |---|---|
     | Breast | "Breast health, warning signs and screening guidance" |
     | Cervical | "Cervical health, HPV and screening guidance" |
     | Oesophageal | "Swallowing symptoms and relevant risk factors" |
     | Colorectal | "Bowel symptoms, family history and screening guidance" |
     | Prostate | "Prostate symptoms and screening discussions" |

3. Picking a cancer → its intro, then the Encouraging Fact, then the
   questions. The pre-screening gate comes first for anyone who never
   answered on the packages screen (§2.2). Intro copy comes from the
   backend:
   - `tier_legend` (from `cancer-pre-screening-content`'s
     `before_you_begin`) for the "Know your result" colour list: `label`
     and `meaning`, with dots coloured by index Green/Yellow/Orange/Red.
   - `screening_note` for the "Screening is scored separately." box.
   - The collapsed "IMPORTANT DISCLAIMER" holds, in order: `title`, the
     `intro_paragraphs`, the `important_notes` other than `screening_note`, then the config's
     `disclaimer`.

   Everything else on the intro is fixed UI copy (open any check from
   https://staging.mywellnesshealth.co.ke/assessments/cancer to see it):
   - The "← Cancer" back link (to the Cancer hub).
   - The hero: "CANCER HEALTH CHECK", "Understand your {breast |
     cervical | oesophageal | colorectal | prostate} health.",
     "Self-paced", "Confidential".
   - "Your path to better {…} health", "What you'll get", "Before you
     continue".
   - The "Prefer WhatsApp?" panel ("Open WhatsApp ↗" →
     `https://wa.me/254706349849?text=Hello%20My%20Wellness%20Health.%20I%20want%20to%20complete%20a%20cancer%20health%20check.`).

   A required tick, "I have read and agree to the Terms and Conditions of
   Use." (linking to the web `/terms` page), enables "Continue to
   assessment".

   The Encouraging Fact screen shows a fixed heart icon, the
   heading "Encouraging Fact" and `encouraging_fact.text`. Web doesn't
   render the `emoji`. It has "Continue", "← Back to instructions" (back
   to the intro) and "← Cancer" (back to the Cancer hub).

---

Last verified against the code on 2026-11-19.

## Your visit (every assessment)

The visit a result led to: one status for the latest booking made from that result, from the
booking itself, the facility (records through the SHR, or the booking completed) and the
person's own answers (result page, WhatsApp, the SHR attendance check, or a visit recorded on
the health-check card). On the web it is the booked-facility card (facility name, town and
county, the booked services and the booking status, the visit date) shown in place of the
result's facility/booking button; tapping it opens that booking's summary on the facility
booking screen (see it on staging after booking from any result). Endometriosis v3.2 keeps its
own post-visit follow-up and shows no card.

```
GET  /api/assessments/<slug>/session/<id>/visit/
POST /api/assessments/<slug>/session/<id>/visit/   {"attended": true | false}
→ 200 { "visit": null | {
    "booking_id": "...",
    "state": "booked" | "awaiting_attendance" | "attended_reported" | "attended_verified" | "not_attended" | "cancelled",
    "title": "Did you make it to your appointment?",
    "message": "Your visit at Mind Clinic on 13 November 2026 has passed. Let us know whether you were able to attend.",
    "service": "...", "facility": "..." | null, "facility_town": "...", "facility_county": "...",
    "date": "2026-11-13" | null, "when": "13 November 2026" | null,
    "booking_status": "confirmed", "booking_status_label": "Confirmed",
    "ask_attendance": true,
    "attendance_question": "Did you make it to your appointment?",
    "replaces_booking": true } }
```

The score response (`GET .../score/`) carries the same object as `visit`.

- The card shows `facility`, the town and county, `service` (comma-separated services) and
  `booking_status_label` as badges, and `when`. For `awaiting_attendance`, `not_attended`,
  `cancelled` and `attended_verified` it also shows `message`. When `ask_attendance` is true,
  offer "Yes, I attended" and "No, I didn't" under the card and POST the answer; show the
  `visit` that comes back.
- While `replaces_booking` is true (booked, awaiting an answer, attended), hide the result's
  booking and follow-up-request buttons so nobody books twice. They come back for
  `not_attended` and `cancelled`. The emergency "Visit a healthcare facility now" button is
  never hidden.
- The answer is the person's own report; facility records make it `attended_verified`.
- 400 when there is no visit to confirm (nothing booked, or cancelled).

### What the facility found (after an attended visit)

Every assessment, 26 November 2026. Once the visit is `attended_reported` or
`attended_verified`, the same object also says what the facility found. The screening result
itself never changes; the card's headline, colour and the booking buttons follow the outcome.
See it on staging: book from any result, answer "Yes, I attended", then answer the question on
the card (https://staging.mywellnesshealth.co.ke/assessments).

```
POST /api/assessments/<slug>/session/<id>/visit/
  {"outcome": "all_clear" | "diagnosed" | "waiting",
   "condition": "<conditions[].value>",      // with "diagnosed"
   "other": "Kidney stones",                 // optional, with condition "other"
   "confirm_detected": true | false}         // the answer to outcome.confirm_question
→ 200 { "visit": { ...as above...,
    "tone": "green" | "care" | null,
    "ask_outcome": true,
    "outcome": null | {
      "state": "all_clear" | "due_again" | "diagnosed" | "waiting" | null,
      "answer": "all_clear" | "diagnosed" | "waiting" | null,
      "diagnosis": "Prediabetes" | null,
      "all_clear_until": "2027-11-26" | null,
      "question": "What did the facility tell you?",
      "options": [{"value": "all_clear", "label": "Everything was okay"},
                  {"value": "diagnosed", "label": "I was diagnosed with a condition"},
                  {"value": "waiting", "label": "I'm still waiting for my results"}],
      "conditions": [{"value": "diabetes", "label": "Diabetes"}, ...,
                     {"value": "other", "label": "Another condition"}],
      "confirm_question": "Did the facility tell you that you have prediabetes?" | null } } }
```

- `outcome` is null before the visit is attended. When `ask_outcome` is true, ask under the
  card: `confirm_question` first when it is set (Yes: POST `{"outcome": "diagnosed",
  "confirm_detected": true}`; No: show `question` and send `"confirm_detected": false` with
  that answer), otherwise `question` with `options`. For "diagnosed", show `conditions` and POST
  the chosen `value` (with `other` for "Another condition"). Show the `visit` that comes back.
- When `tone` is set, show `title` and `message` as a banner above the card: `green` (no concerns
  found) and `care` (diagnosed, naming `diagnosis`). For `waiting` and `due_again` show
  `message` under the card.
- `replaces_booking` stays true for `all_clear` (until `all_clear_until`), `diagnosed` and
  `waiting`; for `due_again` it is false, so the booking buttons come back for the next check.
- `confirm_question` comes from a diagnosis in the person's DHA record. It is never shown as a
  diagnosis until they confirm it. `diagnosis` is only ever what they gave or confirmed.
- 400 when the visit isn't attended yet, the answer isn't one of `options`, or "diagnosed" has
  no valid `condition`.

A booking with no result page (a referral from a blood pressure or blood sugar reading) asks
the same questions on the booking's own page. Its booking response carries `session: null`.

```
GET  /api/bookings/<booking_id>/visit/
POST /api/bookings/<booking_id>/visit/   {"attended": true | false} or the outcome body above
→ 200 { "visit": { ...the same visit object... } }
```

- Show it on the booking screen when `session` is null; a booking with a `session` asks on that
  result instead. 404 for someone else's booking.
- Attendance reminders for these bookings carry `"session_id": null` and
  `"url": "/bookings/<booking_id>"`.

## Anxiety (GAD-7), Depression (PHQ-9) and Stress (PSS-4) results

Mental Health v3 (15 November 2026). The web result page uses the platform's own result
design with the v3 content and rules: finish a check on staging to see it
(https://staging.mywellnesshealth.co.ke/assessments/phq9,
https://staging.mywellnesshealth.co.ke/assessments/gad7,
https://staging.mywellnesshealth.co.ke/assessments/stress). Everything it shows comes
from the fields below; the app shows them as given and decides nothing.

### What `GET /api/assessments/<slug>/session/<id>/score/` adds

`result_display.kind` is `"mental_result"` and `result_display.mental_result` is:

```json
{
  "instrument": "phq9",
  "completion_status": "COMPLETE",
  "safety": "none",
  "score": 12, "max_score": 27,
  "severity": "Moderate", "symptom_label": "Moderate depressive symptoms",
  "recommendation_summary": "Some depressive symptoms were reported and may merit discussion with a qualified professional.",
  "summary": "Some depressive symptoms were reported and may merit discussion with a qualified professional.",
  "actions": ["Arrange structured psychological support to discuss the symptoms you reported.", "This check identifies when professional care may be needed, not why symptoms occur. ..."],
  "referral_state": "clinical-followup",
  "referral_title": "Clinical Follow-Up Needed",
  "care_professional": "A psychologist or appropriately qualified therapist. ...",
  "care_timeframe": "Arrange an appointment within 1–2 weeks.",
  "follow_up_offered": true,
  "consultation_offered": true, "consultation_message": "...",
  "coping_intro": "...", "coping_note": "...",
  "coping_steps": [{ "title": "Talk to someone you trust", "text": "..." }],
  "functional_impact": null,
  "phq9_item1": 2, "phq9_item9_positive": false,
  "rules_version": "mental-v3-2026-11-15"
}
```

| Field | Meaning |
|---|---|
| `completion_status` | `COMPLETE`, `SAFETY_HOLD` (a safety answer paused the check) or `INCOMPLETE` (an item is unanswered: no total, no range) |
| `safety` | `none`, `follow_up` (same-day clinical safety assessment: an "Unsure" safety answer, or any PHQ-9 question 9 answer other than "Not at all"), `immediate` (a "Yes" safety answer: emergency pathway), `unconfirmed` |
| `score` | The total to show, or `null` (a safety hold on PHQ-9/GAD-7, or an unfinished check). Stress keeps its score under a safety panel |
| `symptom_label` | PHQ-9/GAD-7 only, e.g. "Moderate anxiety symptoms". Always `null` for Stress: show "No validated severity classification" and never a range |
| `summary`, `actions` | The "Recommended next steps" intro and list, in every state |
| `referral_state` | `""` (no referral card), `clinical-followup` (the orange card) or `emergency-referral` (the red card) |
| `referral_title`, `care_professional`, `care_timeframe` | The card's heading, "Recommended healthcare professional" and "Clinical review timeframe" |
| `follow_up_offered` | Show the **Request Mental Health Follow-Up** button, on its own between the orange card and the contact card |
| `coping_steps` | "Coping Strategies You Can Try" with `coping_intro` and `coping_note`; empty means don't show the section |
| `functional_impact` | Stress only: `PRESERVED`, `AFFECTED` or `MARKED`, from the new question below. It, not the score, decides Stress's referral |

The response also has `mental_page`:

```json
{
  "data_key": "MWH_DEPRESSION_DATA",
  "data": { "firstName": "...", "fullName": "...", "assessmentReference": "...", "assessmentDate": "2026-11-15",
            "completionStatus": "COMPLETE", "score": 12, "phq9Item1": 2,
            "safety": { "completed": true, "level": "NONE", "phq9Item9Positive": false, "immediateDanger": false },
            "recommendation": { "summary": "...", "consultationOffered": true, "consultationMessage": "..." },
            "functionalImpact": null },
  "care": { "...": "the continuing-care state, below" }
}
```

`data` is the data the approved v3 pages read. `care` is the same as
`GET .../mental-care/`.

`mental_page.view` is the whole result page, section by section, in order: draw each
section that isn't `null` in the app's own result design, with its text as given. It is
checked against the approved v3 pages for every result, so the app needs no wording or rules
of its own.

| Section | Shows |
|---|---|
| `header` | `eyebrow`, `title`, `subtitle` (then the first name and assessment date) |
| `safety` | The red (`level: "immediate"`) or orange (`"follow_up"`) safety panel: `kicker`, `title`, bold `lead` then `message`, the professional and timeframe, one `button` (`action: "emergency"` opens the facility screen; `"safety_follow_up"` requests follow-up and books), `emergency` numbers with their `heading` and `disclaimer`, and `small`. Depression and Anxiety show nothing else during a safety hold |
| `result` | `eyebrow`, `chip`, `heading`, `description`, the `score_card` (`label`, `sub`, `score` or "—" when null, `/ max_score`, `foot`) and an optional `warning` |
| `next_steps` | `kicker`, `title`, `intro`, numbered `steps`, the `care` card (professional and timeframe; orange for `referral_state: "clinical-followup"`), and when `follow_up` is set: its button, then `emergency_heading`, the numbers and `emergency_disclaimer`; then `note` |
| `coping` | `kicker`, `title`, `intro`, `items` (`title` bold, then `text`), `note` |
| `report` | The report card's `kicker`, `title`, `text`, with Download, Email and Share |
| `retake` | The Retake button's label, or `null` for none (test accounts may still retake a safety hold) |
| `footer_nav` | Whether to show "Back to dashboard" and "Other assessments" |
| `footer` | `text`, then `company` on its own line |

On the web the continuing-care panel (below) sits after these sections and before Retake.

### Buttons

| Button | Call |
|---|---|
| **Request Mental Health Follow-Up** (and, on a same-day safety hold, the safety follow-up button) | `POST /api/assessments/<slug>/session/<id>/mental-care/` with `{"action": "request"}`, then open booking with the config's `screening` CTA (§5 "Booking from a result"); for the safety button the booking label is "Safety follow-up". Say it's a request, never a confirmed appointment |
| **Visit a healthcare facility now** (red card, `referral_state: "emergency-referral"`) | The facility screen for this session (`/facility-booking?source=session&id=<session id>`; see it from an immediate-danger result on staging). Its candidates endpoint returns `urgency: "urgent"` for this result |
| **Download Report**, **Email**, **Share** | The report endpoints (§6). The PDF carries the same text as the page |
| **Retake** | No wait for these three: `can-start` returns `allowed: true` and `retake_wait_text: "at any time"`. Start the new session with `"retake": true`; without it you get the finished session back. The approved page shows no Retake on a safety-only result (`presentation.mental_safety_only`); there the web adds "Retake this assessment (test account)" only when `can-start.is_test_account` is true |

### The new Stress question

Stress has a ninth question, `functional_impact` (radio), after the four PSS-4 items:
"How has stress affected your daily life over the last 30 days?" with `preserved` /
`affected` / `marked`. It comes from `GET /api/assessments/stress/` like every other
question.

### Continuing care

```
GET  /api/assessments/<slug>/session/<id>/mental-care/
POST /api/assessments/<slug>/session/<id>/mental-care/
     {"action": "check_in", "response": "APPOINTMENT_BOOKED", "appointment_date": "2026-12-01"}
     {"action": "request"}
     {"action": "reminders", "opt_in": true}
     {"action": "immediate_danger", "answer": "yes" | "no"}
→ 200
{
  "id": "...", "status": "RECOMMENDED", "status_label": "Recommended", "active": true,
  "urgency": "APPOINTMENT_1_2_WEEKS", "urgency_label": "...",
  "referral_state": "clinical-followup", "recommended_professional": "...", "timeframe": "...",
  "appointment_at": null,
  "check_in": { "open": false, "due_at": "2026-11-29T...", "question": "Have you been able to access the care recommended after your last assessment?",
                "options": [{ "value": "ATTENDED_REPORTED", "label": "I have seen a healthcare professional" }, "... six in all"],
                "message": null },
  "can_request_follow_up": true,
  "reminders": { "opt_in": false, "available": true },
  "reassess_suggested_at": "2026-12-13T...",
  "comparison": { "previous_score": 12, "previous_date": "2026-11-01", "change": "increased",
                  "message": "Your reported depressive symptoms have increased since your previous assessment." },
  "earlier_referral": { "session_id": "...", "can_request_follow_up": true, "date": "2026-11-01",
                        "status": "NOT_YET", "message": "Your previous assessment recommended a clinical review. ..." },
  "rules_version": "mental-v3-2026-11-15",
  "danger_check": { "applies": true, "needed": true, "answer": null,
                    "question": "Are you in immediate danger right now?",
                    "detail": "For example, you have harmed yourself or taken an overdose, or you plan to act on these thoughts now.",
                    "options": [{ "value": "yes", "label": "Yes, I am in danger now" },
                                { "value": "no", "label": "No, I am not in immediate danger" }],
                    "help": "If you need help now: Befrienders Kenya: +254 722 178 177, or go to your nearest hospital, ..." }
}
```

- **The safety follow-up step comes first.** When `danger_check.needed` is true (someone
  answered "Yes" or "Unsure" to the safety question, or above "not at all" to Depression
  item 9, and hasn't answered this yet), show only this, before the result page: the
  `question` in bold, `detail`, one button per option (the "yes" one red), and `help` in a
  red box. Post `{"action": "immediate_danger", "answer": "<value>"}`, then fetch the score
  again: the answer changes the result. "yes" is the emergency page and referral; "no" is
  the same-day safety follow-up. It can be answered once (`code: "already_answered"`
  after that; `"not_needed"` when `applies` is false). Until it is answered a "Yes" to the
  safety question stays an emergency. Thoughts of self-harm alone are not treated as
  imminent danger (Smart Referral guides).
- Show the check-in question with its six options only while `check_in.open` is true.
  `appointment_date` is optional and only for `APPOINTMENT_BOOKED`. After an answer,
  show `check_in.message` and `status_label`.
- The reminder checkbox shows when `reminders.available`; its text on the web is "Remind
  me to check in about my recommended care and when to repeat this health check.", with
  "Reminders never show your answers, score or result."
- `comparison` (same check, same person, never across checks) and `earlier_referral`
  (an older recommendation still open; its follow-up request posts to its own
  `session_id`) show above the check-in when not `null`.
- 400 `{"detail", "code"}` for an unknown action or answer, a bad date, or `code: "closed"`
  once a clinician has closed it. 404 for another person's session or another check.
- A retake never closes a recommendation; only a clinician does (wellness-admin).

On the dashboard's health-check cards (§7), `mental_care` carries the same object for these
three (`null` for every other card); the web shows the panel inside the card.

Reminders (push data types `mental_care_checkin` and `mental_care_reassess`, with `url`
the result page) are only sent to people who turned them on, and only once the server
switch is on. See [`push-notifications.md`](./push-notifications.md).

## Sexual & Urinary Health Check V15

`sti-uti` and `sti-uti-followup` use their own flow, built from the locked `mwh_su_v15.html`.
Its questions follow the order symptoms were tapped and its safety screens interrupt on the
tap, so it can't be walked by `current_index`. `POST .../answers/` and `.../answers/batch/`
now return 400 for both slugs; **a mobile build that still uses them can't complete this
check**. The question bank and flow rules are in
[`reference-sexual-health-v15.md`](./reference-sexual-health-v15.md)
(`GET /api/mobile-guide/reference-sexual-health-v15.md/`). Port the wording, order and question
conditions as they are. See it working on staging at
https://staging.mywellnesshealth.co.ke/assessments/sti-uti. Screens use the platform's shared assessment design: the usual question layout (top bar,
Exit, section progress, choice cards) and the shared result-page cards, not the source file's look.
Don't show "Why we ask" text.

```
GET  /api/assessments/<slug>/session/<id>/sexual-health/
POST /api/assessments/<slug>/session/<id>/sexual-health/
     { "action": "...", "snapshot": { "pregnant", "symptoms": [...], "answers": {...}, "position": { "stage", "page_index" } } }
```

Create or resume the session with the usual `POST .../session/`. Both calls return the state:
`version` (`"15"`, or `null` for a session finished before V15: use the older result page),
`session_id` (it can change, see `restart`), `slug`, `status`, `reference`, `completed_at`, `sex`,
`profile_diabetes`, `pregnant`,
`symptoms` (in tap order), `answers` (multi-select answers are arrays), `position`, `outcome`
(`care` / `pregnancy` / `safety` / null), `pep` (`return_after`, `ready`, `acknowledged`),
`care` and, on the follow-up slug, `checkin`. `sex: null` means the profile has no gender:
ask the patient to add it.

Each action sends the whole snapshot. The server validates it and recomputes safety and
routing, so never treat the client's routing as final.

| `action` | Effect | Refused with `code` |
|---|---|---|
| `save` | Stores the snapshot, for resuming later | `pep_paused`, `not_in_progress`, `profile_incomplete` |
| `finish` | Completes the check and returns `care` | As `save`, plus `safety_active` if a safety screen applies, and `invalid` with no symptom (or "None of the above") chosen |
| `exit_pregnancy` | Records a pregnant "Yes" or "Not sure" exit | As `save` |
| `end_safety` | Records "End assessment" on a safety screen | As `save` |
| `pep_pause` | Starts the 24-hour pause from the HIV exposure screen | As `save` |
| `pep_resume` | Ends the pause once `pep.ready` is true (immediately for QA accounts in `TEST_USER_EMAILS`) | `pep_paused` |
| `restart` | Clears answers, keeping any PEP pause. From a safety or pregnancy exit it creates a **new session** (no payment, no cooldown), so read `session_id` | `cooldown` after a real result |

After `end_safety`, show the start screen and call `restart` when the patient starts again.
On load, an `outcome` of `safety` also shows the start screen, and `pregnancy` shows the
pregnancy exit.

`care` holds the result copy: `id` (`pyelo`, `combined`, `vvc`, `sti`, `uti`, `unclear`), `title`,
`reason`, `action`, `tag`, `colour`, `priority` (`level`, `label`, `message`), `guidance`,
`summary_pathway`. It is care navigation, never a diagnosis.

**Day-7 check-in.** A patient whose check reached care guidance with symptoms gets one
invitation on day 7 (`data.type: "sexual_health_checkin"`, `data.url`,
`data.assessment_slug: "sti-uti-followup"`). It's free. `checkin` gives `available`,
`available_at`, `symptoms`, `care_id` and `care_title`; `save` and `finish` return
`checkin_not_open` before day 7, and `finish` returns `safety_active` when `fu_danger` is "Yes"
or "Not sure". It's a platform check-in, never a clinician-directed follow-up.

**The result page.** For `outcome: "care"`, show the `care` copy, the conditional notices, the
"View my answers for a clinician consultation" dropdown, a booking button labelled with the
config's `screening` CTA `label` (it opens the facility flow for this session, §5 "Booking from
a result", with that label; the day-7 check-in summary's button does the same) and the shared
"Your health report" card
(the site's one report card, §6: Download Report, Email, Share). It has no Back or Print button, unlike the source file. Show
"Restart this assessment" only when `can-start.allowed`: during the 182-day wait it's hidden and
the server refuses it. It's also hidden on the PEP return screen, because it can't skip the pause.

**Finished results are locked.** There's no way to change a finished health check or submitted
check-in: `save`, `finish` and any other change return `not_in_progress`. The check-in summary has
no Back or Print button either, only its booking button and "Return to initial assessment result".
Actions and report exports are audit-logged with no clinical
content.

**Reports.** `POST .../report/` and the email endpoint work as for other assessments once the
session is completed, returning the V15 clinician report.
Its content follows `SU_Report_Final.pdf`; its logo, footer and fonts match the Cancer reports. It
never shows an assigned pathway; skipped questions read NOT ANSWERED; a submitted day-7 check-in is
added to its health check's report. A check-in session's report is that same document. The session score's
`result_display.sexual_health` still gives the older fields, mapped from V15.

**WhatsApp.** The bot sends a secure web link for both slugs instead of asking questions.

## Endometriosis Health Check

`endometriosis` and `endometriosis-dependent` run **version 3.2** (`version: "3.2"`), built
from the 13 November 2026 adult and dependent questionnaires, the v3.2 Rules and the v3.2
results and report designs. **The server drives every screen.** The app holds no questions,
options, branching, safety rules or wording for this check: it shows the screen the server
sends and posts back what was tapped or typed. The website and the WhatsApp bot run the same
screens on the same engine, so a check can move between all three channels.

`POST .../answers/` returns 400 for these slugs. Session, payment, age, gender and dependant
consent steps are unchanged.

### Screens

```
GET  /api/assessments/<slug>/session/<id>/endometriosis/screen/                 the current screen
POST /api/assessments/<slug>/session/<id>/endometriosis/screen/  {"click": 7}    tap choice 7
POST /api/assessments/<slug>/session/<id>/endometriosis/screen/  {"field": 12, "value": "5"}   type into field 12
```

Both return `{"screen": {...} | null, "state": {...}}`. `state` is the full flow state
(below). `screen`:

| Field | Meaning |
|---|---|
| `title` | The screen's heading. |
| `text` | Everything else to show above the choices, as plain text: the label line, the question, context, notices and warnings. `*text*` marks bold. Show it exactly, in order. |
| `choices` | The tappable items, in display order: `{index, kind, label, selected, disabled}`. Post `index` back as `click`. |
| `fields` | Inputs: `{index, id, type, label, min, max, options}`. `type` is `number`, `date`, `range` (0–10 pain rating), `select` (with `options: [{value, label}]`) or `text`. Post `index` back as `field` with `value`. |
| `phase`, `mode`, `cursor` | Where the engine is (for analytics and debugging only; don't branch on them). |
| `multi` | `true` when the current question takes several answers. |
| `notice` | A validation message to show (e.g. "Choose up to three descriptions that best match your pain."). |

**Choice kinds:**
- `opt`: an answer option. Single-choice questions: show as radio cards. When `multi` is true,
  show checkboxes and post each tap; the server returns the screen with `selected` updated.
- `set`: a special answer such as "I do not remember", "I am unable to rate it".
- `contact`: the optional care-navigation contact choice under "What support would be most
  useful to you right now?".
- `next`: the screen's Continue / Finish button (`label` says which). Show it disabled while
  `disabled` is true.
- `back`: Back.
- `button`: any other button (part intros, "Skip this section", information screens).

Tap → `POST {"click": index}` → render the `screen` that comes back. Answering never moves on
by itself: the person taps the `next` choice, as on the website. A typed value is one
`POST {"field": index, "value": "..."}` (send the raw text; dates as `YYYY-MM-DD`).

**Day counts** (e.g. "On how many days in the past 30 days did this pain affect your
activities?", a `number` field with `min` 1 and `max` 30): post the value as it is typed, so
the `next` choice turns on as soon as the number is valid; don't wait for the field to lose
focus. A value outside `min`–`max`, or not a whole number, is not saved: the screen comes back
with `notice` "Enter a whole number from 1 to 30." (the field's own limits) and `next` still
disabled. Show the notice under the field. See
https://staging.mywellnesshealth.co.ke/assessments/endometriosis/start.

**The entry screen comes first.** Every time an unfinished check is opened (read
`GET .../endometriosis/`: `status` isn't `completed` and `pause` is `null`), show the entry
screen before calling `GET .../endometriosis/screen/`. For the dependent pathway it comes after
the dependant consent (and payment), never before it. A restart is a new session, so it shows
again. Nothing on it is sent to the API: it's a client-side gate, and its button stays disabled
until every condition below is met. Screen it on
`https://staging.mywellnesshealth.co.ke/assessments/endometriosis/start` (adult) and
`https://staging.mywellnesshealth.co.ke/assessments/endometriosis-dependent/dependants`
(dependent, after choosing the young person and confirming consent).

- Both: a hero ("ENDOMETRIOSIS HEALTH CHECK", Self-paced / Confidential / Guidance-led), a
  pathway chip ("ADULT PATHWAY", or for a dependant "{NAME}'S PATHWAY" in capitals, e.g.
  "AMANI'S PATHWAY"; "YOUNGER DEPENDENT PATHWAY" only when `first_name` is empty), a
  three-step path, four "What you'll get" cards, an open "IMPORTANT DISCLAIMER", the tick "I
  have read and understood the health and safety information above.", a "Prefer WhatsApp?"
  card (it opens WhatsApp support, `254706349849`, with a fixed message that never includes the
  child's name), the button "Continue to health check" and a line under it saying what's still
  missing.
- Dependent only: a "{name}'s menstrual-health baseline" panel with five tags, a tip, and a
  second tick: "I am {name}'s parent or legal guardian. I will involve {name} in answering
  questions about her own experience, as appropriate for her age and understanding." There is
  no "Has {name} started her periods?" question here: the questions themselves ask it.
- **The child's name:** wherever the design says "your dependent", "the dependent",
  "your dependent's" or "the dependent's", show the state's `first_name` ("Amani", "Amani's").
  Only when `first_name` is empty does the design's own wording stay.
- Back from the entry screen goes to the Endometriosis learn-more page (adult) or the
  dependant picker (dependent), not to the intro page, which would forward straight here again.
- "Continue to health check" then calls `GET .../endometriosis/screen/`, which returns
  "Before You Begin" (below).

**Before You Begin, every time.** `GET` is opening the check, so it always returns the "Before
You Begin" screen first, also when continuing part-way through. Its Continue choice may have
`index: -1`; post it like any other. Only call `GET` when the check is opened, and afterwards
always render the `screen` the last `POST` returned (calling `GET` again shows Before You Begin
again).

**Pain ratings** ("At its worst, how severe has this pelvic pain been?", adult `Q5a` and dependent
`D-Q5a`): both screens have six face buttons (`kind: "button"`, labels "0 out of 10", "2 out of
10", "4 out of 10", "6 out of 10", "8 out of 10", "10 out of 10"), and a `range` field (adult
`pain`, 0–10, plus "I am unable to rate it"). Show the faces as one row of 6 using the same six
illustrated faces as the Period & Pain Tracker (`vitals-medications-appointments.md`), each with
its number under it; never emoji. A face tap sets exactly its own score; the slider still sets any
number from 0 to 10. The face matching the rating is pink; for an odd rating (e.g. 7) the next
face up (8) is lightly highlighted as the nearest guide, and the odd number is still what is
saved. The dependent screen also has a `range` field
`depPain` (0–10) and an optional `select` field `mwhPainDaysSelect` ("In the last 30 days, how
many days did you experience this pain?", 0–30 days), a "{n}/10" bubble, the slider (No pain … Worst pain) and the
"Pain level: {n}/10 · {descriptor}" line from the screen text, with the days dropdown under it. A
face tap is `{"click": index}`; the slider sends `{"field": index, "value": "7"}`; the dropdown
sends its `value` ("" clears it). The server keeps the category the questionnaire scores plus the
exact rating and days in `state.extra` (`dependentPainScore`, `dependentPainDays30`).
Screen it on staging under the dependent Endometriosis check.

**Dependants:** the server already puts the young person's name into every dependent screen
("Is Amani experiencing any of these symptoms right now?"). Show it as sent.

See the screens on `https://staging.mywellnesshealth.co.ke/assessments/endometriosis/start`
(adult) and `https://staging.mywellnesshealth.co.ke/assessments/endometriosis-dependent/dependants`
(dependent, after choosing the young person and confirming consent).

### When `screen` is null

The server confirms every safety pause and every ending itself; the app never decides them.

- `state.pause` set: the check is paused for safety (24 hours from the alert). Show the result
  page (below) with `state.pause_reasons`. Until `state.pause.ready`, show the countdown to
  `state.pause.lock_until` ("Assessment available in HH:MM:SS"). When ready, adults answer
  "Have you received healthcare assessment for the symptoms that paused this check?" with
  `Not yet` / `Yes, I attended and was assessed` / `I attended but was not assessed`, sent as
  `POST .../endometriosis/ {"action": "resume", "snapshot": {"visit_status": "NOT_ASSESSED" |
  "ASSESSED" | "ATTENDED_NOT_ASSESSED"}}`. Dependents just send `resume`. Then `GET` the screen:
  the safety questions start again. See `https://staging.mywellnesshealth.co.ke/assessments/endometriosis/start`
  after an emergency answer.
- `state.status == "completed"`: show the result page.

### The flow state

```
GET  /api/assessments/<slug>/session/<id>/endometriosis/
POST /api/assessments/<slug>/session/<id>/endometriosis/   {"action": "resume" | "restart", "snapshot": {...}}
```

Fields: `version`, `session_id`, `slug`, `population` (`adult` | `dependent`), `status`,
`reference`, `completed_at`, `first_name`, `age`, `assent`, `can_restart`, `answers`, `extra`,
`position`, `exit` (`full`, `short`, `pregnancy-confirmed`, `pregnancy-uncertain-periods`,
`pregnancy-uncertain-stopped`), `pause`, `pause_reasons`, `pending_visit`, `post_done`,
`followup_ready` and `result`.

`followup_ready` is `true` once we know about the visit: we've sent the "How was your visit?"
prompt (for a booking made from this check, 2 days after its date; or, for a RED pause with no
booking, when its 24-hour lock ends), a booking from this check is completed, or SHR shows its
visit closed. Until then the visit follow-up below stays hidden, and the server refuses it
(`followup_not_ready`). The prompt's `data.url` / `data.session_id` open this check's page.

`version: null` means the session finished before v2.2 (use the older result endpoints).
`version: "2.3"` means it finished on v2.3: `result` has the older shape (`screen.heading`,
`screen.intro`, `screen.steps`, ...) and nothing more can be answered. An unfinished v2.3 check is
carried over to v3.2 automatically the first time it is opened.

### The result page

`state.result` (v3.2) is the object the v3.2 results design renders. Build the page exactly as
`https://staging.mywellnesshealth.co.ke/assessments/endometriosis/start` shows it once a check is finished:

| Field | Use |
|---|---|
| `priority` | `P0`, `P1`, `P2`, `P3`, `P4`, `P5`, `PREGNANCY_HANDOVER` or `SAFETY_NOT_ASSESSED`. Picks the heading, badge and pathway tag below. |
| `safety.red` | `true` only for `P0` / `P1`: red styling, the alert line and the facility button. |
| `safety.reasonLabels` | The current warning symptoms reported (RED only). |
| `diagnosisStatus` | `diagnosed`, `suspected` or `none`. |
| `clinical.reportedIssues` | "What you reported": each answer that reports a problem, in the questionnaire's own wording (e.g. "Bleeding between periods", "Bleeding after sex", "Bloating"), one line each with a tick. No explanation (the report has the detail). Hide the whole "What you reported" box when the list is empty. |
| `clinical.resultIntro` | The paragraph under the heading; when empty show "Your responses were reviewed using the current care-routing rules. This health check cannot diagnose or exclude endometriosis." |
| `clinical.guidanceTitle`, `clinical.guidance`, `clinical.steps` | Not shown on the page (the report uses them). "Personalised next steps" shows the short heading and guidance below instead. |
| `clinical.tipTitle`, `clinical.tipCopy` | The "Important to know" card ("When to return" for `P5`). |
| `clinical.hasPain` | `true` when pain was reported anywhere (including a RED safety answer). Show "Open Period & Pain Tracker" under the report buttons only when true; never show it otherwise. It has a slow pink glow (4.4 s loop between background `#eff6f4` / border `#dceae7` and background `#fff0f7` / border `#ef9abd` with a pink halo); with reduced motion, no animation and a faint pink ring. |
| `postAssessment` | `visitCompletedAndAssessed`, `supportGroupInterestRecorded`, `researchInterestRecorded` (see below). |
| `report.assessmentId`, `report.date` | Reference and date. |

| `priority` | Heading | Badge | Pathway tag |
|---|---|---|---|
| `P0` | Visit a Healthcare Facility Immediately | RED — Emergency | EMERGENCY CARE |
| `P1` | Visit a Healthcare Facility Today | RED — Same-day care | SAME-DAY CARE |
| `P2` | Clinical Follow-Up Needed | Clinical follow-up needed | SPECIALIST CLINICAL FOLLOW-UP |
| `P3` | Clinical Follow-Up Needed | Clinical follow-up needed | CLINICAL FOLLOW-UP |
| `P4` | Continue Your Clinical Care Plan | Continue existing care | ONGOING CLINICAL CARE |
| `P5` | Your Health Check Is Complete | Health check complete | ASSESSMENT COMPLETE |
| `PREGNANCY_HANDOVER` | Continue Care at Your Antenatal Clinic ("Confirm Pregnancy and Arrange Care" when `clinical.menstrual` mentions "possible") | Antenatal care handover | ANTENATAL CLINIC |
| `SAFETY_NOT_ASSESSED` | Safety Check Not Completed | Safety check required | SAFETY ASSESSMENT REQUIRED |

"Personalised next steps" (after the pathway tag), by `priority`:

| `priority` | Heading | Guidance |
|---|---|---|
| `P0` | Visit a healthcare facility immediately | Go to a healthcare facility immediately. |
| `P1` | Visit a healthcare facility today | Visit a healthcare facility today. |
| `P2`, `P3` | Complete your clinical follow-up | Complete your clinical follow-up recommendation. |
| `P4` | Continue your care plan | Continue your clinician’s care plan. |
| `P5` | Health check complete | No further endometriosis follow-up is indicated by these answers. |
| `PREGNANCY_HANDOVER` | Continue maternity care | Continue care at your antenatal clinic. ("Arrange pregnancy confirmation and appropriate care." when `clinical.menstrual` mentions "possible") |
| `SAFETY_NOT_ASSESSED` | Complete your safety check | Complete your safety check before continuing. |

When `clinical.hasPain` is true and the result isn't RED, add " Record your pain in the Period &
Pain Tracker." to the guidance. Under it: "Assessment for" / "Endometriosis status", then the
fixed note "Recommendations are based on the answers provided."

RED alert line: `P0` "Do not delay emergency care to finish the questionnaire or download a
report."; `P1` "Arrange same-day clinical assessment. Seek emergency care immediately if severe
warning signs develop."

"Endometriosis status": `diagnosed` "Previously diagnosed (patient or caregiver reported)",
`suspected` "Previously suspected by a clinician (reported)", `none` "No endometriosis diagnosis
reported".

**Report:** the usual report endpoints return the v3.2 clinical report PDF (password-protected
as for every assessment), also during a safety pause.

**Retake:** show "Retake this assessment" at the bottom of the result page only when
`can_restart` is true; it sends `{"action": "restart"}`. Under it: "Back to dashboard" /
"Other assessments", the disclaimer line and "Standard Wellness & Clinical Advocacy Ltd".

**After your visit** (inside "Personalised next steps", only for `P0`–`P3`, and only when
`followup_ready` is true):
- RED (`P0`/`P1`, a safety pause): "After receiving medical care, complete your follow-up
  questions." followed by the safety-pause recheck.
- `P2`/`P3`, finished, while `post_done.visit` is unset: "After your clinical appointment,
  complete your follow-up questions." and the button "Follow-up questions after your visit",
  which opens the visit part (below).

**Support and research card** (left column, under "Important to know"): only when
`diagnosisStatus` is `diagnosed`, the result isn't RED, and at least one of
`postAssessment.supportGroupInterestRecorded` / `researchInterestRecorded` is `false`. Kicker
"OPTIONAL SUPPORT", title "Support and research", then each question not yet recorded with "Yes,
I'm interested" / "Not now":
- support: adult "Would you like information about an endometriosis support group?", dependent
  "Would {first_name} like information about an endometriosis support group?"
- research: adult "Would you like information about endometriosis research opportunities?",
  dependent "Would you like information about research opportunities that may be relevant to
  {first_name}?"
- privacy line: adult "Optional. Expressing interest does not enrol you in a group or study.",
  dependent "Optional. Expressing interest does not enrol the young person; appropriate consent
  and assent are required."

A tap sends `POST .../endometriosis/ {"action": "interest", "snapshot": {"kind": "support" |
"research", "choice": "yes" | "no"}}` and returns the new state (the question then disappears).
Asking again returns 400 `interest_recorded`; a result without a diagnosis, or a RED one,
returns 400 `interest_unavailable`.

### Optional parts after a finished check

Not offered while paused or for a RED result. From `state.post_done`:

- The visit part only through "Follow-up questions after your visit" above (`P2`/`P3`, once
  `followup_ready` is true).
- The support part as its own button under the left column while `post_done.post` is unset:
  adult "Continue to Part 11 · Support and Research", dependent "Support and preferences".

Run a part on the same screen endpoint with `part`: `GET .../endometriosis/screen/?part=visit`
(or `support`) opens it, then post taps with the same `part`:
`POST {"part": "visit", "click": 3}`. `screen: null` means the part is saved; show the result
page again with the remaining buttons.

## Hypertension and Diabetes Health Checks (MWH26)

From 2026-11-25 `hypertension` and `diabetes` run the **MWH26** questions, scoring and results
(the 2026-11-25 Clinical Colour Scoring specifications and Health Check pages). **The server
drives every screen**: which questions show, what counts as answered, the colour, the
screening card and all wording come from the API. The app shows what it is sent and posts back
what was chosen. The website and the WhatsApp bot run the same flow, so a check can move
between channels. Web: https://staging.mywellnesshealth.co.ke/assessments/hypertension and
`/assessments/diabetes` (after the switch below is on there).

**Switch.** New sessions only use MWH26 when the server setting `METABOLIC_MWH26_ENABLED` is
on. A session started before that keeps the older questions and the generic answer loop (§3).
Tell them apart with `GET .../metabolic/`: an older session returns 400 with
`code: "legacy"`; keep using §3 for it. For an MWH26 session `POST .../answers/` and the
offline batch return 400.

Session start, payment and the entry screen are unchanged. Age and sex come from the profile
and are never asked. Dependants and assisted patients are not offered these checks.

### The flow

`GET /api/assessments/<slug>/session/<id>/metabolic/` returns the state.
`POST` the same URL with `{"action": ..., "snapshot": {...}}` and get the new state back.
Errors are 400 with `error.detail.code`: `legacy`, `payment_required`, `completed`,
`not_active`, `profile`, `gate`, `incomplete`, `diagnosed_locked`, `invalid` (the message is safe to show).

| `action` | `snapshot` | What it does |
|---|---|---|
| `gate` | `{"gate": {"diagnosis": "neither"\|"htn"\|"dm", "pregnant": "Yes"\|"No"\|"I’m not sure"\|null}}` | The "Before we begin" answers. `pregnant` only for women, and only with `diagnosis: "neither"`. |
| `save` | `{"answers": {<question id>: <value>, ...}, "position": {"cursor": "<question id>"}}` | Replaces the stored answers with this **full set** (send back every answer in `answers`, changed one included). |
| `finish` | optional `answers` as above | Scores and stores the result. Refused with `incomplete` while a shown question is unanswered, unless an emergency answer is "Yes". |
| `restart` | none | Clears an unfinished check. |

State fields:

- `stage`: what to show.
  - `"diagnosis"`: the question in `gateQuestions.diagnosis` (`label`, `options[{value,label}]`, `note` shown under it). Post `gate`.
  - `"eligibility"` (women): "Age and pregnancy status", "This Health Check is intended for adults aged 18 or older who have not been diagnosed with hypertension." (diabetes for `diabetes`), then `gateQuestions.pregnancy` (`label`, `options`). Post `gate`.
  - `"profile"`: the profile has no date of birth or sex; send them to complete it.
  - `"exit"`: show `exit.head`, `exit.text`, then `exit.emergencyHelp` as an alert. `exit.targets[]` (only when the masterclass is live) are buttons: `label`, open the Living Well page with `?diagnosis=<diagnosis>`. Offer "Change my answer" (back to the diagnosis question; for `kind: "pregnancy"` back to the pregnancy question) only when `exit.canChangeAnswer` is true. It is false after under 18, and after "Yes, diagnosed" for everyone except test accounts: the server then refuses `gate` and `restart` with code `diagnosed_locked`.
  - `"questions"`: the question screens below.
  - `"result"`: finished; open the result page.
- `firstName`, `age`, `sex`, `reference`, `status`.
- `answers`: every stored answer (also for questions hidden now). Send it back, changed, on `save`.
- `questions[]`: the questions to show now, in order. Fields: `id`, `label`, `type`, `options`,
  `sub`, `help`, `why`, `urgent`, `tobaccoInfo`, `ui` (below).
- `sections[]`: `{title, desc, questions[ids]}` for the section header and progress.
- `missing[]`: shown questions still unanswered. `urgentSelected`: an emergency answer is "Yes".
- `maxScreeningMonth`: the latest month allowed for a past test (`"YYYY-MM"`).
- `unsure[]`: once nothing is missing, the "Before your results" screen: `{id, title, help}` per
  item, texts in `text.clarify` (`tag`, `title`, `intro_one`, `intro_many` with `{n}`, `alert`,
  `edit` button per item, `continue` button). "Complete this question" opens that question; after
  saving it come back here. "Continue to results" posts `finish`. Skip the screen when `unsure` is
  empty.

Question types and the value to send:

| `type` | Show | Value |
|---|---|---|
| `single` | one choice from `options` | the option text |
| `multi` | several from `options`; `ui.exclusive` options clear the others (and are cleared by them) | list of option texts |
| `familyAge` | number field (`ui.input.label`, `placeholder`) and a "`ui.input.unknownLabel`" tick | `"70"`, or `"I don’t know"` |
| `measurement` | weight and height fields (`ui.input.weightLabel` etc.) and "`ui.input.unknownLabel`" | `{"weight": "68", "height": "165"}` or `{"unknown": true}` |
| `waist` | waist field | `{"cm": "84"}` or `{"unknown": true}` |
| `screening_month` | month picker up to `maxScreeningMonth` (`ui.input.label`), and two ticks hidden once a month is picked: `ui.input.neverLabel`, `ui.input.unknownLabel` | `"YYYY-MM"`, `"Never"` or `"I do not remember the date"` |
| `screening_result` | one choice from `ui.choices[{value,label}]` | `"normal"`, `"abnormal"` or `"unknown"` |

`ui` (show what is present, in this order): `knowYourNumbers` box (`title`, `items[{label,value,unit,text}]`, `note`) above the question; "Why we ask" (`why`) before the options when `ui.whyPlacement` is `"before"`, else after; `sub`, `help`; `standardDrink` (collapsible: `summary`, `lines`); `medicationExamples[{label,text}]`; the input; `medicationCaution`; `optionInfo[option] = {what, why}` as an "Explore more" under that option; `urgentNotice` as an alert when "Yes" is chosen on an `urgent` question. After a "Yes" to a question with `ui.tobaccoInfo`, show its own screen (`title`, `text`, `note`, Back and Continue) before the next question.

Next question: the next shown question after this one that is in `missing`; when nothing is
missing, the `unsure` screen or `finish`.

### The result page

`GET .../score/` as for every check (§5.2). For an MWH26 result `result_display` is built from
the stored result: `title` and `body` are the engine's, `action_summary` is the colour's list
("Continue a healthy lifestyle." for Green; "What you can focus on: Modifiable risk factors" with
"You reported:" for Yellow; "What made your result Orange"; "What made your result Red"),
`critical_notice` is the Red alert. `presentation.primary_action.label` is "Urgent clinical
review needed" for Red. New field **`metabolic_result`** is the stored result (null for other
checks and older results); show from it, after "Important to know":

- `clinicianReview[]` (each a paragraph, may be empty),
- `uncertaintyNotice` (null on Red),
- `emergencyHelp` in bold.

### Screening actions in the screening card

`GET /api/assessments/<slug>/session/<id>/screening-reminder/` returns the card;
`POST` the same URL returns the new card:

- `{"action": "save", "channels": ["whatsapp", "email"], "date": "YYYY-MM-DD"}` sets or changes the reminder,
- `{"action": "cancel"}`,
- `{"action": "add_annual"}` ("Add to my annual check-up").

400 with `error.detail.detail` (safe to show) when refused.

Card fields:

- `canPrompt`: false on Red; show nothing.
- `otherRedNotice`: when the other check is Red, show it and no test actions.
- `available`: the screening test is due. Then show the "Recommended test" box: each
  `tests[].title`, `combinedNote` when both tests are due, then:
  - no `reminder`: "Add reminder" opens the form: "Receive your reminder via:" WhatsApp and Email
    ticks (disabled when `channels.whatsapp`/`channels.email` is false), "When should we remind
    you?" date between `minDate` and `maxDate`, "Save reminder", "Uses your registered contact
    details when connected to My Wellness Health.", and "Cancel editing" when editing.
    Without a channel or date show "Select WhatsApp or Email and a valid reminder date."
  - a `reminder`: "Reminder saved" with Test (`tests` titles joined with "and"), Date, Reminder
    times (`timeLabel`, `timezoneLabel`), Reminder via, Venue (`venue`), "Important to remember"
    (`remember`), and "Edit reminder" / "Cancel reminder".
  - "Add to my annual check-up" (disabled and reading "Added to my annual check-up" once every
    test's `assessmentType` is in `annual.added`). On success show "Recommended test selection
    saved to your annual check-up."; after cancelling, "Reminder cancelled."
- `otherCheck`: `{title, text, button, href}` while the other check isn't complete; the button
  opens that check.

Reminders go out at 09:00 and 16:00 East Africa Time on the date, by the chosen channels, and stop
when a blood pressure (Hypertension) or blood sugar (Diabetes) reading is logged after it was set,
or the person replies DONE on WhatsApp. Added tests show on the annual plan with
`added_by_you: true` (see `annual-wellness-plan.md`).

### Offline

With the switch on, `GET /api/assessments/<slug>/offline/` returns
`{"flow": "metabolic", "pathways": {"male": {...}, "female": {...}}, "gate": {...}, "exits": {...}}`:
both pathways' questions with their show rules (`dependsOn`/`when`, `dependsContains`/`contains`),
for showing questions with no connection. Send the answers with `gate` and `save` when back
online; the server checks every rule again and its state wins.

## Sexual & Urinary Health result (sessions finished before V15)

For these older sessions, `result_display.sexual_health` drives the page. `pathway` is one of
`STI`, `UTI`, `COMBINED`, `KIDNEY_INFECTION`, `VULVOVAGINAL_CANDIDIASIS`, or `UNREVIEWED`
(no pathway assigned). It is a care pathway, never a diagnosis.

- `safety_urgent`: red-flag symptoms or pregnancy. Show the safety alert and "Visit a
  healthcare facility immediately" instead of the booking step, whatever the pathway.
- `hiv_not_tested`: offer confidential HIV testing (the `hts` CTA) on every pathway
  except `UNREVIEWED`.
- `presentation.partner_notification_offered` and `presentation.followup_offered`
  (`followup_window` gives the timing): extra actions.

**The page web shows** (`presentation.layout: "sexual_health"`; open an older `sti-uti`
result at `https://staging.mywellnesshealth.co.ke/assessments/sti-uti/complete`), top to
bottom:

- Back link, and "Assessment not final" (`UNREVIEWED`) or "Assessment complete".
- "Your personalised health summary", "Sexual & Urinary Health Check", "Confidential care
  pathways, clear next steps and support options.", then "{first name} · {completion date}".
- **"Your care pathway" card**, a fixed title, description and "**Important:** {note}" per
  `pathway`:

  | `pathway` | Title | Description | Note |
  |---|---|---|---|
  | `UNREVIEWED` | "Your care pathway is not yet available" | "A completed assessment and a validated clinical pathway are needed before personalised guidance can be displayed." | "The assessment has not supplied a verified pathway. Please complete the questionnaire or contact your care team." |
  | `STI` | "STI care pathway" | "Your reported symptoms may be associated with a sexually transmitted infection or another condition. A confidential clinical review can determine whether examination and testing are needed." | "This is a care pathway, not a confirmed STI diagnosis." |
  | `UTI` | "UTI care pathway" | "Your reported urinary symptoms may occur with a urinary tract infection or another condition. A healthcare professional can determine the appropriate investigations and care." | "This is a care pathway, not a confirmed UTI diagnosis." |
  | `COMBINED` | "Combined STI and UTI care pathway" | "Your responses contain overlapping sexual and urinary symptoms. Both STI-related and urinary causes may need assessment; one questionnaire cannot establish which is present." | "This pathway does not confirm an STI, UTI, or both." |
  | `KIDNEY_INFECTION` | "Kidney infection care pathway" | "Your reported symptoms could indicate an upper urinary tract concern, including a possible kidney infection. Arrange a medical assessment today rather than waiting for routine follow-up." | "This pathway is not a kidney infection diagnosis. Fever, side or back pain, and urinary symptoms can have other causes." |
  | `VULVOVAGINAL_CANDIDIASIS` | "Vulvovaginal candidiasis care pathway" | "Your reported vaginal or vulval symptoms can occur with candidiasis (thrush), but also with other causes of irritation or discharge. A clinician can assess whether examination or testing is appropriate." | "This pathway does not diagnose candidiasis. Similar symptoms can occur with other conditions, including some STIs." |

  With `safety_urgent`, the card adds "Safety alert: do not delay in-person clinical
  assessment."
- **"Recommended next steps"**, with one line under the heading: "This is a safety alert,
  not an additional diagnostic pathway. Do not wait for routine coordination."
  (`safety_urgent`), "No pathway guidance can be issued until the assessment is
  validated." (`UNREVIEWED`), "This care pathway warrants a prompt in-person review."
  (`KIDNEY_INFECTION`), otherwise "A navigator or provider can confirm appointment details
  and any external clinical or laboratory charges." Then one row:
  - `safety_urgent`: "Visit a healthcare facility immediately" / "Seek urgent in-person
    assessment for the reported danger signs.", button "Go now". It opens a message,
    "Urgent medical assessment" / "Visit a healthcare facility immediately. Do not wait
    for a booking confirmation.", with "Close". No booking.
  - `UNREVIEWED`: "Continue your assessment" / "Return to the questionnaire to complete
    your responses.", button "Continue", which retakes (§5's Retake). Only when
    `can-start.allowed`.
  - `KIDNEY_INFECTION`: "Visit a healthcare facility today" / "Symptoms in this pathway
    may need prompt clinical examination and urine testing. Seek emergency care if very
    unwell, fainting, confused, or unable to keep fluids down.", button "Get assessed".
    It opens "Same-day medical assessment" / "Arrange an in-person healthcare facility
    assessment today for possible kidney infection. If you are seriously unwell, seek
    emergency care immediately.", with "Close". No booking.
  - Otherwise: "Book a confidential consultation", button "book", which books the
    config's `screening` CTA (§5 "Booking from a result"). Its description: `STI`
    "Discuss sexual health symptoms, examination, and appropriate confidential testing.",
    `UTI` "Discuss urinary symptoms and any urine tests required.", `COMBINED` "Discuss
    both urinary and sexual health symptoms so appropriate tests can be selected.",
    `VULVOVAGINAL_CANDIDIASIS` "Discuss vulval/vaginal symptoms and the appropriate
    examination or testing before treatment."
  - Plus, when `hiv_not_tested` and not `UNREVIEWED`: "Arrange confidential HIV testing
    (HTS)", button "Explore", which books the `hts` CTA. Its text is "You reported that
    you have not tested for HIV. Seek the urgent medical care shown above first; do not
    delay PEP assessment or emergency care for routine HTS booking. A provider can discuss
    confidential HIV testing." with `safety_urgent`, otherwise "You reported that you have
    not tested for HIV. You can discuss voluntary, confidential HIV testing with a trained
    healthcare provider, regardless of your assigned care pathway."
  - "Request confidential partner notification support" when
    `presentation.partner_notification_offered` (opens "Notify a partner" below), and
    "Arrange {followup_window} follow-up review" when `presentation.followup_offered`
    (opens `/assessments/sti-uti-followup/start`).
  - Unless `safety_urgent` or `UNREVIEWED`: "Clinical consultation and laboratory
    charges, where applicable, are separate and confirmed by the provider."
- **"Your health journey"**, a fixed list (ticked = done):
  - `safety_urgent`: "Safety concern identified" ✓, "Immediate in-person evaluation
    needed", "Clinician-directed testing and treatment".
  - `KIDNEY_INFECTION`: "Kidney infection care pathway assigned" ✓, "Same-day medical
    assessment recommended", "Clinician-directed testing and treatment".
  - `UNREVIEWED`: "Pathway awaiting validation".
  - Otherwise: "Assessment responses reviewed" ✓, "Care pathway assigned (not a
    diagnosis)" ✓, "Recommended clinical evaluation", "Testing if advised by a clinician",
    "Follow-up" (with " as directed" when `followup_recommended`).
- **"Your health report"** (the site's one report card, §6), when
  `presentation.show_report_card`: "Download your personalised assessment report to keep or bring to your healthcare appointment.", "Download Report" ("Preparing…"),
  "Email", "Share" (§6), then "Download saves a password-protected PDF report. Email sends
  that PDF to you. Share sends it to a healthcare professional you choose."
- **"Your privacy matters"**: "Your assigned care pathway is based on the information you
  provided. It is not a diagnosis and cannot confirm or exclude an STI, UTI, kidney
  infection or vulvovaginal candidiasis. A qualified clinician can advise on testing and
  treatment. Partner notification support is voluntary and must use a secure,
  consent-based process."
- "Retake assessment" ("Starting…") when `can-start.allowed`, and "Other assessments".
- Footer: "MY WELLNESS HEALTH · Standard Wellness & Clinical Advocacy Ltd", then "These
  care pathways are based on reported symptoms, not confirmed diagnoses, and are not a
  substitute for clinical assessment. **Seek immediate medical attention for urgent
  symptoms or potential HIV exposure requiring time-sensitive PEP evaluation.**"

The partner link sends `presentation.partner_notification_pathway` as its `pathway`: see
"Notify a partner" in §5.


## Emergency warnings while answering

The answer response, the batch answer response and the session response all carry
`emergency_text` (a string or `null`). When it isn't null, show it in a prominent
alert. When it's null, show no alert. The patient can still carry on answering.

To show the warning as soon as a choice is tapped, before Next (as web does), ask the
server about the picked answer. Nothing is saved:

```
POST /api/assessments/<slug>/session/<session_id>/emergency-preview/
{ "question_key": "swallow_liquids", "answer": "no" }
→ 200 { "emergency_text": "<warning>" | null }
```

The server applies the same rule as after saving, over the saved answers plus this pick: a
skipped question never warns, and a warning from an earlier saved answer stays. Show the
alert while `emergency_text` isn't null and remove it when a new pick returns null. Only
call it for questions whose `emergency_on` isn't empty. `404` if the session isn't the
caller's.

Changing an answer can delete other answers even when those questions stay
visible (in V2.12, changing the chemical-injury camera test answer clears the
general camera test answers), so re-read answers after any Back navigation.

## Offline assessments

Offline is the one exception to the rule that the API decides everything: with no
connection, the app applies skip rules and warnings from data it downloaded. Scoring
and results stay on the server, so they appear only after reconnecting. Paying and
starting the session also need a connection.

**Which assessments.** All of them. `400` with `code: "offline_not_available"` from the
download below means the assessment is paused, so it isn't available online either.

### Download the questions and rules

```
GET /api/assessments/<slug>/offline/
X-Mobile-Client-Secret: <the app's build-time secret>
```

Without the right secret you get `403`. The response depends on the assessment:

- **`flow` is present** (Sexual Health and Endometriosis): follow "Sexual Health and
  Endometriosis offline" below.
- **Otherwise:** the assessment detail, where each question also has `skip_if`,
  `auto_answer_if`, `terminate_on` and `skip_next_on`, plus `offline_safety` and
  `profile_answers` (the person's `age` and `gender`).
- **Demo-restricted account:** always the plain detail plus `profile_answers`, with no
  `flow` and no `offline_safety`, even for Sexual Health and Endometriosis. Those two
  still can't be sent as a batch (`400`), so for a demo account run them online only.

### Choose the next question

Keep `answers`, a map of question `key` to answer. After each answer, from the next
question onward:

1. If the question's `key` is in `profile_answers`, use that value as its answer and apply the
   steps below to it. Don't show it, and don't send it in the batch.
2. If the answer equals `terminate_on`, or is in it when it's a list, stop: the
   assessment is finished.
3. If the answer equals `skip_next_on`, drop any answer to the next question and skip it.
4. If `skip_if` is true, drop that question's answer and skip it.
5. If `auto_answer_if.condition` is true, set the answer to `auto_answer_if.value` and
   move on. Don't show it, and don't send it in the batch.
6. Otherwise, show the question.

A rule is `{ "op", "field", "value", "clauses" }`, and `answers[field]` is compared with
`value`:

| `op` | True when |
|---|---|
| `eq`, `neq` | equal, not equal |
| `in`, `not_in` | in the `value` list, not in it |
| `contains` | `value` is one of the comma-separated selected values |
| `lt`, `lte`, `gt`, `gte` | the answer is a number and compares true. A blank or non-numeric answer is always false |
| `and`, `or`, `not` | combine `clauses`. `not` has one clause |

A missing rule is false. Only run this walk from the session's `current_index`.

**Warnings.** While offline, show a question's `emergency_text` when its answer is in its
`emergency_on`. Online, use the response's `emergency_text`.

**Mental health safety.** `offline_safety` is a list of
`{ "when": <rule>, "summary", "actions": [...] }`, empty for other assessments. As soon as
a `when` rule is true, show that `summary` and `actions` prominently and keep them up until
the server's result arrives. This must not wait for a connection. The online
detail carries the same list, so show it there as well.

### Send the answers when back online

```
POST /api/assessments/<slug>/session/<session_id>/answers/batch/
{ "answers": [ { "question_index": 2, "answer": { "weight_kg": 68.5, "height_cm": 170 } },
               { "question_index": 3, "answer": "no" } ] }
→ 200 { "applied_count": 2, "next_index": 4, "terminate": false, "completed": false,
        "reference": null, "emergency_text": null, "error": null }
```

Send the final answers in question order, up to 200 at a time. The server checks each
one as it would a live answer. Retrying the same batch is safe.

- Remove the first `applied_count` answers from the local queue.
- `error` isn't null: the server stopped there. Throw away the rest of the queue, re-read
  the answers and carry on online from `next_index`.
- `completed` or `terminate` is true: fetch the result.
- `400`: that assessment can't be sent as a batch.

### Sexual Health offline

This doesn't use the question walk or the batch. While online, call its `GET` state once so
the session is ready. The download gives `flow`, `slug`, `version`, `symptoms` and
`answer_catalog`. If `version` differs from the version the app was built for, carry on only
online.

While offline, the app applies the check's question conditions and safety screens itself, as
described in its section, and queues each action with its snapshot. Back online, send the
queued actions in order to the flow's usual `POST`:

- `200`: remove it from the queue and send the next.
- `400`: stop and throw away the rest of the queue, then `GET` the state and carry on from
  it. The server's state is final, including `outcome`, `pause` and `result`.

A safety pause starts when its action reaches the server, not when it happened offline.

**Endometriosis v3.2 runs online only:** every screen comes from the server, so there is no
offline mode for it. Show "You're offline" and let the person continue once connected.

## Oesophageal Cancer V2.12 score fields

V2.12 stores `unresolved_clinical_actions`, `prevention_factors` and
`navigation_advice` on the `RiskScore` row, but **they are not in the API**:
the score response leaves them out, like the other Cancer output-contract codes
(§5). Don't expect them in the score response. The advice already reaches the screen
through `result_display` (the screening section's `description`), so show `result_display`.
