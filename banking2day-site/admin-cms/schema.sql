-- ============================================================
--  Banking2Day CMS — Database schema for Supabase (PostgreSQL)
--  Run this whole file once in: Supabase Dashboard → SQL Editor → New query → Run
--  It creates every table, security policy, and seed row the site needs.
-- ============================================================

-- ---------- 1. PRODUCTS (loan/card/deposit comparison rows) ----------
create table if not exists products (
  id            bigint generated always as identity primary key,
  category      text    not null default 'personal_loan',  -- personal_loan | credit_card | home_loan | fixed_deposit | business_loan ...
  initials      text    not null,                           -- neutral badge, e.g. "LP1"
  provider      text    not null,                           -- neutral name, e.g. "Loan Provider 01"
  highlight     text,                                       -- one-line note
  rate_label    text,                                       -- displayed value, e.g. "10.49% p.a."
  rate_value    numeric,                                    -- numeric form for sorting/filters
  status        text    not null default 'Live',            -- Live | Paused
  review_state  text    not null default 'Checked',         -- Checked | Source due
  last_checked  date    not null default current_date,
  sort_order    int     not null default 0,
  created_at    timestamptz not null default now()
);

-- ---------- 2. ARTICLES (Learn / guides) ----------
create table if not exists articles (
  id            bigint generated always as identity primary key,
  title         text    not null,
  category      text    not null default 'Money Guide',
  excerpt       text,
  body          text,
  author        text    not null default 'Research Desk',
  status        text    not null default 'Draft',           -- Draft | Review | Published
  views         text    not null default '0',
  image_url     text,
  published_at  timestamptz,
  created_at    timestamptz not null default now()
);

-- ---------- 3. PROMOTIONS (thank-you offer cards) ----------
create table if not exists promotions (
  id            bigint generated always as identity primary key,
  slide         int     not null default 1,
  category      text,
  badge         text,
  title         text    not null,
  copy          text,
  button_label  text    not null default 'Learn more',
  detail_label  text,
  detail_value  text,
  image_url     text,
  enabled       boolean not null default true,
  sort_order    int     not null default 0,
  created_at    timestamptz not null default now()
);

-- ---------- 4. LEADS (consumer enquiries from the public site) ----------
create table if not exists leads (
  id            bigint generated always as identity primary key,
  ref           text    unique,                             -- e.g. "B2D-1048" (auto-filled by trigger below)
  name          text    not null,
  email         text,
  phone         text,
  product       text,
  amount        text,
  city          text,
  status        text    not null default 'New',             -- New | Contacted | Qualified | Closed
  consent       boolean not null default false,
  created_at    timestamptz not null default now()
);

-- ---------- 4b. SUBSCRIBERS (newsletter sign-ups) ----------
create table if not exists subscribers (
  id            bigint generated always as identity primary key,
  email         text    not null unique,
  source        text    not null default 'footer',
  status        text    not null default 'Subscribed',       -- Subscribed | Unsubscribed
  created_at    timestamptz not null default now()
);
alter table subscribers enable row level security;
create policy "public subscribe"          on subscribers for insert with check (true);
create policy "admin read subscribers"    on subscribers for select using (auth.role() = 'authenticated');
create policy "admin update subscribers"  on subscribers for update using (auth.role() = 'authenticated');

-- ---------- 4c. CREDIT CHECKS (free credit-score sign-ups) ----------
create table if not exists credit_checks (
  id            bigint generated always as identity primary key,
  name          text    not null,
  phone         text,
  email         text,
  status        text    not null default 'New',              -- New | Contacted | Converted | Closed
  consent       boolean not null default true,
  created_at    timestamptz not null default now()
);
alter table credit_checks enable row level security;
create policy "public submit credit check"  on credit_checks for insert with check (true);
create policy "admin read credit checks"     on credit_checks for select using (auth.role() = 'authenticated');
create policy "admin update credit checks"   on credit_checks for update using (auth.role() = 'authenticated');

-- auto-generate a friendly ref like B2D-1048 from the row id
create or replace function set_lead_ref() returns trigger as $$
begin
  if new.ref is null then
    new.ref := 'B2D-' || (1000 + new.id);
  end if;
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_set_lead_ref on leads;
create trigger trg_set_lead_ref before insert on leads
  for each row execute function set_lead_ref();

-- ---------- 5. SITE SETTINGS (trust toggles, feature flags) ----------
create table if not exists site_settings (
  key           text    primary key,                        -- e.g. "allow_browsing_without_otp"
  label         text    not null,
  description   text,
  enabled       boolean not null default true,
  sort_order    int     not null default 0
);

-- ---------- 6. CALCULATOR DEFAULTS (seed values per calculator) ----------
create table if not exists calculator_defaults (
  key             text    primary key,                      -- e.g. "personal_loan_emi"
  label           text    not null,
  default_amount  numeric,
  min_amount      numeric,
  max_amount      numeric,
  default_rate    numeric,
  default_months  int,
  foir            numeric,                                  -- eligibility only
  updated_at      timestamptz not null default now()
);

-- ---------- 7. ADMIN PROFILES (role flag on top of Supabase Auth users) ----------
create table if not exists profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  full_name     text,
  role          text not null default 'admin',
  created_at    timestamptz not null default now()
);

-- create a profile row automatically whenever a new auth user signs up
create or replace function handle_new_user() returns trigger as $$
begin
  insert into public.profiles (id, full_name) values (new.id, coalesce(new.raw_user_meta_data->>'full_name', new.email));
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();

-- ============================================================
--  ROW LEVEL SECURITY
--  Public (anon) can: read live content, submit a lead.
--  Signed-in admins can: do everything.
-- ============================================================
alter table products            enable row level security;
alter table articles            enable row level security;
alter table promotions          enable row level security;
alter table leads               enable row level security;
alter table site_settings       enable row level security;
alter table calculator_defaults enable row level security;
alter table profiles            enable row level security;

-- helper: is the current request an authenticated user?
-- (anyone you create in Supabase Auth is treated as an admin here)

-- PRODUCTS
create policy "public read products"  on products for select using (true);
create policy "admin write products"  on products for all  using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');

-- ARTICLES (public sees published only; admin sees all)
create policy "public read published articles" on articles for select using (status = 'Published' or auth.role() = 'authenticated');
create policy "admin write articles"           on articles for all    using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');

-- PROMOTIONS (public sees enabled only)
create policy "public read enabled promos" on promotions for select using (enabled = true or auth.role() = 'authenticated');
create policy "admin write promos"         on promotions for all    using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');

-- LEADS (public can submit; only admin can read/update)
create policy "public submit lead" on leads for insert with check (true);
create policy "admin read leads"   on leads for select using (auth.role() = 'authenticated');
create policy "admin update leads" on leads for update using (auth.role() = 'authenticated');

-- SITE SETTINGS
create policy "public read settings" on site_settings for select using (true);
create policy "admin write settings" on site_settings for all    using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');

-- CALCULATOR DEFAULTS
create policy "public read calc defaults" on calculator_defaults for select using (true);
create policy "admin write calc defaults" on calculator_defaults for all    using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');

-- PROFILES
create policy "owner read profile"  on profiles for select using (auth.uid() = id);
create policy "owner write profile" on profiles for update using (auth.uid() = id);

-- ============================================================
--  SEED DATA  (matches the content already on the site)
-- ============================================================
insert into products (category, initials, provider, highlight, rate_label, rate_value, status, review_state, sort_order) values
  ('personal_loan','LP1','Loan Provider 01','Quick digital process','10.49% p.a.',10.49,'Live','Checked',1),
  ('personal_loan','LP2','Loan Provider 02','Flexible repayment','10.80% p.a.',10.80,'Live','Checked',2),
  ('personal_loan','LP3','Loan Provider 03','Minimal documentation','10.99% p.a.',10.99,'Live','Checked',3),
  ('personal_loan','LP4','Loan Provider 04','Broad eligibility','11.99% p.a.',11.99,'Paused','Source due',4),
  ('credit_card','CI1','Card Issuer 01','Popular cashback card','Up to 5% cashback',null,'Live','Checked',5),
  ('home_loan','HF1','Home Finance Provider 01','Wide branch network','8.35% p.a.',8.35,'Live','Checked',6)
on conflict do nothing;

insert into articles (title, category, excerpt, author, status, views) values
  ('How much home loan EMI can you comfortably afford?','Home Loans','Balance down payment, tenure, interest and emergency savings.','Research Desk','Published','18.4K'),
  ('The 10-minute digital banking fraud safety check','Banking Safety','Protect your UPI, cards and mobile banking each month.','Aarav Mehta','Published','12.9K'),
  ('Selling property? Understand the banking paperwork','Money Guide','Payment trails, loan closure letters and capital-gains records.','Research Desk','Review','0'),
  ('Five things to check on every credit card statement','Credit Cards','Catch unexpected charges, fee changes and reward reversals.','Mira Shah','Draft','0')
on conflict do nothing;

insert into promotions (slide, category, badge, title, copy, button_label, detail_label, detail_value, enabled, sort_order) values
  (1,'Loan planning','Popular tool','Plan your EMI before you decide','See how amount, rate and tenure change your monthly repayment.','Open EMI calculator','Access','Free',true,1),
  (2,'Credit health','Recommended','Build healthier credit habits','Learn the practical steps that may strengthen your credit profile.','Read credit guide','Guide','5 min',true,2),
  (3,'Savings','Smart step','Create a financial safety cushion','Use a simple framework to begin planning an emergency fund.','Explore money guides','Access','Free',false,3)
on conflict do nothing;

insert into site_settings (key, label, description, enabled, sort_order) values
  ('allow_browsing_without_otp','Allow browsing without OTP','Visitors can compare and calculate before sharing any details.',true,1),
  ('show_referral_disclosure','Show referral disclosure on comparisons','Display the commercial relationship notice near every result.',true,2),
  ('show_review_dates','Display review dates on products','Show the last-checked date on each comparison card.',true,3),
  ('enable_whatsapp_widget','Enable WhatsApp support widget','Show the floating chat launcher on public pages.',true,4)
on conflict (key) do nothing;

insert into calculator_defaults (key, label, default_amount, min_amount, max_amount, default_rate, default_months, foir) values
  ('personal_loan_emi','Personal Loan EMI',500000,50000,2000000,10.5,36,null),
  ('business_loan_emi','Business Loan EMI',1000000,100000,50000000,15,36,null),
  ('home_loan_emi','Home Loan EMI',3000000,500000,50000000,8.5,240,null),
  ('mudra_loan_emi','Mudra Loan EMI',300000,50000,1000000,11,36,null),
  ('personal_loan_eligibility','Personal Loan Eligibility',null,null,null,12,60,0.50),
  ('home_loan_eligibility','Home Loan Eligibility',null,null,null,8.5,240,0.60),
  ('fixed_deposit','Fixed Deposit',500000,50000,10000000,7,36,null),
  ('post_office_fd','Post Office FD',500000,50000,10000000,7.5,60,null),
  ('nps','NPS',5000,500,100000,10,null,null),
  ('gst','GST',10000,100,1000000,18,null,null)
on conflict (key) do nothing;

-- Done. Next: create an admin user in Supabase Dashboard → Authentication → Users → Add user.
