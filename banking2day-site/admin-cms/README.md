# Banking2Day CMS — setup guide

This package turns the Banking2Day site into a **real, editable CMS** with a live database,
a real admin login, and content that saves permanently and shows up on the public pages.

It uses **[Supabase](https://supabase.com)** — a hosted PostgreSQL database with built-in
authentication and an API that browser pages can call directly. **There is no server for you
to run or maintain** — Supabase hosts the database and API; your pages stay static files.

```
banking2day-cms/
├── schema.sql            ← run once in Supabase to create all tables + seed data
├── b2d-cms.js            ← the data layer; load on every page (admin + public)
├── admin.html            ← the real admin app: login + edit products, articles,
│                            promotions, leads, calculator defaults, settings
├── public-example.html   ← shows public pages reading the SAME live data
└── README.md             ← this file
```

---

## Step 1 — Create a Supabase project (free)

1. Go to **https://supabase.com** → sign up → **New project**.
2. Pick a name and a strong database password, choose a region near your users, click **Create**.
3. Wait ~2 minutes for it to provision.

## Step 2 — Create the database

1. In your project, open **SQL Editor** (left sidebar) → **New query**.
2. Open `schema.sql` from this folder, copy **all** of it, paste into the editor.
3. Click **Run**. You should see “Success”. This creates every table, the security rules,
   and seed content that matches the current site.

## Step 3 — Get your two API keys

1. Open **Project Settings → API**.
2. Copy the **Project URL** and the **anon / public** key.
3. Open `b2d-cms.js` and paste them into the two lines at the top:

   ```js
   const SUPABASE_URL  = "https://YOUR-PROJECT-ref.supabase.co";
   const SUPABASE_ANON = "YOUR-PUBLIC-ANON-KEY";
   ```

   > The anon key is safe to ship in the browser — the database’s Row Level Security
   > (created by `schema.sql`) is what actually protects your data. Public visitors can only
   > read live content and submit a lead; only a signed-in admin can change anything.

## Step 4 — Create your admin login

1. Open **Authentication → Users → Add user**.
2. Enter your email + a password, click **Create user** (tick “auto-confirm” if shown).
3. That’s your admin account. Repeat to add more admins.

## Step 5 — Try it

1. Open `admin.html` in a browser (double-click works, or serve the folder — see Step 6).
2. Sign in with the user from Step 4.
3. Edit a product, flip a promotion, change a setting → it saves to Supabase instantly.
4. Open `public-example.html` and refresh → it shows your edited data. This proves the
   public site and admin share one live source.

---

## Step 6 — Connect the real Banking2Day pages

Your existing pages live in the sibling `banking2day-site/` folder. To make any of them read
live data, add these two scripts before `</body>` **and** drop a tiny init snippet in:

```html
<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
<script src="b2d-cms.js"></script>
```

Then replace hard-coded content with a live read. Examples (all in `b2d-cms.js`):

| Where on the site            | Call                                             |
|------------------------------|--------------------------------------------------|
| Landing — rates table        | `await B2D.getProducts('personal_loan')`         |
| Landing — credit cards       | `await B2D.getProducts('credit_card')`           |
| Learn — article cards        | `await B2D.getArticles({status:'Published'})`    |
| Apply page — thank-you offers| `await B2D.getPromotions(true)`                  |
| Apply form submit            | `await B2D.submitLead({name, email, product...})`|
| Any calculator — seed values | `await B2D.getCalcDefault('personal_loan_emi')`  |
| Trust toggles (e.g. chat)    | `await B2D.getSettings()`                        |

`public-example.html` is a complete, working copy of this pattern — copy from it.

> The current `.dc.html` pages are authored in a component format. The simplest path is to use
> the plain-HTML versions in `banking2day-site/` (or the exported standalone build) and wire the
> reads shown above. `admin.html` already fully replaces the old demo admin panel.

---

## Step 7 — Put it online

Because everything is static files + Supabase, you can host on any static host:

- **Netlify** — drag the folder onto https://app.netlify.com/drop. Done.
- **Vercel**, **Cloudflare Pages**, or **GitHub Pages** also work.

Upload the public site folder and `admin.html` + `b2d-cms.js` together. Your admin is then at
`https://yoursite.com/admin.html`. Supabase serves the database from its own cloud — nothing
else to deploy.

---

## What you can edit from the admin

- **Products** — add/edit/delete comparison rows, change rate labels, toggle Live/Paused.
- **Articles** — write guides, move them Draft → Review → Published.
- **Promotions** — manage the thank-you offer cards, show/hide each.
- **Leads** — see every enquiry submitted from the site, update its status.
- **Calculator defaults** — set the starting amount, rate, tenure and FOIR for each calculator.
- **Site settings** — flip trust signals (OTP-free browsing, disclosures, chat widget, etc.).

## Security notes

- Row Level Security is **on** for every table (set up by `schema.sql`).
- Public visitors: read live content + submit a lead. Nothing else.
- Editing anything requires a signed-in admin account.
- Never share your database password or the `service_role` key — only the **anon** key goes in `b2d-cms.js`.

## Costs

Supabase has a free tier that comfortably covers a small site (database, auth, API).
You only pay if you outgrow it. Static hosting (Netlify/Vercel/Cloudflare) is free at this scale.
