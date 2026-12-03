# First Coast Families

Family events, all-ages concerts and kid-friendly places across Northeast Florida.
Live at https://firstcoastfamilies.com (GitHub Pages + Supabase).

## What's here

| Path | What it is |
| --- | --- |
| `index.html` | The public site: This weekend picks, month calendar, Events, Places and Saved tabs, search, Near me,, "List your event" form |
| `advertise.html` | Advertise page: ad spots, prices, request form and Stripe payment |
| `admin.html` | Private admin page: review queue, import sweep finds, feature/unpublish listings |
| `css/site.css` | Shared styles (pastel-blue design, light and dark) |
| `js/config.js` | Your Supabase URL and anon key |
| `js/data.js` | Database client and row mapping shared by both pages |
| `lights.html` + `js/lights.js` | Christmas Lights Map: glowing map pins, "Lit" votes, driving-tour builder, add-a-display and owner-removal forms |
| `supabase/upgrade-2026-12.sql` | Photo columns and the `user_saves` table for signed-in saves (run before merging the Dec 2026 UX update) |
| `supabase/lights.sql` | Tables for light displays and votes, plus the 18 seeded 2026 displays |
| `data/trucks.json` | Food truck data (paused: the Trucks tab is off; restore `js/trucks.js` from git history to bring it back) |
| `data/sweep.json` | New events found by the twice-a-month scheduled task; imported from the admin page |
| `supabase/schema.sql` | Tables, security rules and nightly cleanup |
| `supabase/trucks.sql` | Table for stops posted by truck owners, plus nightly cleanup |
| `supabase/seed.sql` | The 77 listings moved over from the preview |
| `og.png`, `og-lights.png`, `apple-touch-icon.png` | Link preview images for Facebook/iMessage and the home-screen icon |
| `CNAME` | Tells GitHub Pages to serve firstcoastfamilies.com |

## One-time setup

1. **Supabase project.** In Supabase, create a new project named `firstcoastfamilies`.
2. **Database.** SQL Editor → New query → paste `supabase/schema.sql` → Run. Then do the same with `supabase/seed.sql`.
   If the cleanup block at the end of the schema errors, enable `pg_cron` under Database → Extensions and run that block again.
3. **Keys.** Project Settings → API. Copy the Project URL and the `anon` `public` key into `js/config.js`. (Never put the `service_role` key in this repo.)
4. **Sign-in links.** Authentication → URL Configuration: set Site URL to `https://firstcoastfamilies.com` and add `https://firstcoastfamilies.com/admin.html` to Redirect URLs.
5. **Make yourself admin.** Open `/admin.html`, sign in with your email link, and run the one line of SQL it shows you.
6. **GitHub Pages.** Repo Settings → Pages → Deploy from branch `main`, folder `/`. Custom domain: `firstcoastfamilies.com`, then tick Enforce HTTPS once it's offered.
7. **GoDaddy DNS.** Same as playsproutle.com:
   - Four `A` records for `@`: `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`
   - One `CNAME` record: `www` → `zerex77.github.io`
   - Remove GoDaddy's default parked `A` record for `@` if there is one.

## How new events arrive

- On the 1st and 15th, a scheduled task finds upcoming family events and writes them to `data/sweep.json` in this repo.
- On `/admin.html`, tap **Import new finds**, then Approve or Reject each one.
- Venue submissions from the public form land in the same queue.
- Past events are removed automatically every morning by the database itself.

## Food trucks

Paused for now. The tab, map and form are removed from the site. `data/trucks.json`, `supabase/trucks.sql` and the admin approval code are left in place, and `js/trucks.js` is in git history.

## Christmas Lights Map

1. Supabase → SQL Editor → paste `supabase/lights.sql` → Run.
2. Open `/admin.html` → **Christmas lights** → tap **Pin missing locations** (takes about 20 seconds; it looks up each address on OpenStreetMap).
3. Share `firstcoastfamilies.com/lights.html` in local Facebook groups and Nextdoor.

- New displays from the public form land in the review queue; approving one pins it on the map.
- "Is this your home?" requests also land in the queue. Approving a removal deletes the display.
- **Make featured** on the admin page gives a display a gold ring and puts it at the top of the list: that's the spot to sell to light installers and sponsors.
- Displays disappear a week after their last night. The homepage banner shows Nov 10 to Jan 18.

## Photos, locations and sign-in (Dec 2026)

- **Photos:** admin → Live listings (or Christmas lights) → **Add photo**, paste an https link to the venue's own photo or one you took. Cards without a photo show category art.
- **Locations:** admin → **Needs a location** lists upcoming listings with no real address. Type it and tap Save; approving a submission also looks up its address now.
- **Sign-in:** the Saved tab offers an emailed sign-in link so saves sync across devices. Supabase's built-in email only reaches your own team's addresses, so set up custom SMTP (Authentication → Emails → SMTP settings; Resend's free plan works) before families can sign in.

## Autopilot (Dec 2026)

The site keeps itself current:

1. **Mondays and Thursdays**, a scheduled Claude task researches Northeast Florida family events, re-checks upcoming ones for cancellations or changes, and commits `data/sweep.json` to `main`.
2. **6:40 am and 6:40 pm Eastern**, Supabase (`fcf_autopilot()` in `supabase/autopilot.sql`) reads that file and:
   - publishes items marked `"auto": true` (verified on the host's own page) and queues the rest in Review
   - updates dates, times, prices and places on listings it published (never ones you edited)
   - marks `cancellations` (cards show "Canceled" until the date passes)
   - pins new addresses on the map
   - removes events two days after they end
3. Admin → Overview → **Autopilot** shows every action; **Run now** runs it on demand.

### sweep.json item fields
`id` (lowercase-dashes, stable), `kind` (event|concert|place), `name`, `county`, `area` (jax|beaches|pv|wgv|sa|amelia|clay), `venue` (full street address), `lat`/`lng` (optional), `price` (number, 0 = free), `priceNote`, `priceDetail`, `ages` (tot|little|big|teen), `io` (in|out), `start`/`end` (YYYY-MM-DD), `days` (weekly repeats, 0 = Sunday … 6 = Saturday), `time`, `desc` (original wording), `tags` (≤4), `url` (host's page), `image` (https), `auto` (true only when checked on the host's own page), `changeNote`.

`cancellations`: `[{"id": "...", "note": "Canceled for weather"}]`

### Places already on the site: don't add them again
Many places were loaded before the sweep existed (`supabase/seed.sql`, ids without the `place-` prefix, e.g. `jax-zoo`, `alligator-farm`, `castillo`, `hanna-park`). Before adding a place, check its name against `seed.sql` and the other `supabase/*.sql` files as well as `data/sweep.json`. Autopilot also skips a new place whose name matches an existing place (same name, or one name starts with the other) and logs it as "Skipped duplicate".

### Closed venues: never add these
- **MOSH (Museum of Science & History)**, 1025 Museum Circle: closed Sept 1, 2025, building demolished; the new Northbank museum isn't due until about 2028. Skip MOSH events unless it's a pop-up at another venue with its own date and address.
- Before adding any venue's regular programs (shows, feedings, storytimes), check that the venue is open now, not just that an old program page still exists.

### Seasonal markets and festivals
From November through December, each run also looks for family-friendly holiday and Christmas markets (good sources: visitstaugustine.com's Christmas markets article, oldcity.com, floridashistoriccoast.com, fun4firstcoastkids.com holiday shopping and holiday events pages, kidsoutandabout Jacksonville's holiday list). Multi-week markets are one item spanning the season, with `days` for markets open only some days of the week. Tag them `Holiday` and `Market`, plus `Santa` when Santa visits.

### Camps (for the camp guide at /camps.html)
Each research run also adds **day camps open to the public** for school breaks: winter break (late Dec–early Jan), spring break (March) and summer (June–early August). Look for spring break and summer camps on every run from January 1; before January, winter break camps only. Good sources: city and county parks and recreation, YMCA of Florida's First Coast, Jacksonville Zoo, Alligator Farm, GTM Reserve, Cummer, MOCA, St. Augustine Lighthouse, Tree Hill, Jacksonville Arboretum, libraries, art studios, theater companies, sports clubs.

- One item per camp session: `"kind": "event"`, `tags` include `"Camp"` (plus a topic tag), `start`/`end` for the session, `time` ("9 am–3 pm"), `price` per child as a number with the unit in `priceNote` ("per week"), before/after care or member pricing in `priceDetail`, `ages` plus `ageNote` (grades or exact ages), `url` to the registration page, full street address in `venue`. Ids like `camp-mosh-summer-science-2027`.
- A program that repeats many weeks can be one item spanning the season, with the weeks listed in `desc`.
- Camps are left out of the daily agenda automatically and appear on /camps.html, so up to 60 new camp items per run is fine (within the overall cap).

### Money features (supabase/monetize.sql)
- `booking_url` on a listing: its ticket link (Viator or GetYourGuide page). The partner IDs saved in admin → Money are added automatically. `none` hides the Tickets button. Empty = no button. Viator doesn't sell admission to most local attractions, so only hand-picked tour or ticket pages get one (see supabase/aff-links.sql).
- `featured_until`: the star comes off by itself after this date (daily job `fcf-expire-featured`).
- `sponsors`: one live sponsor per spot (`lights`, `home`, `camps`) between its dates. Managed in admin → Money.

### Ads (supabase/ads.sql, advertise.html)
- `advertise.html` is the public page: ad spots with prices (from `ad_products`), a request form, and a Stripe Payment Link button after sending. The pay link carries `prefilled_email` and `client_reference_id` = the order id, so the Stripe payment shows which order it belongs to.
- Admin → **Ads**: orders move requested → approved → paid → active → ended (or cancelled). **Put it live** stars the listing (featured spots) or creates the sponsor row (sponsor spots); **Extend**, **End now**, **Edit** keep the live ad in sync. The daily job marks finished orders ended.
- Admin → Ads → **Ad spots & prices** edits names, prices, run length, Stripe links and which spots show on the page.

**Releasing changes to js/ or css/:** bump the `?v=` number on their `<script>`/`<link>` tags in the five pages (index, lights, camps, admin, advertise), so phones fetch the new files instead of a cached copy.
