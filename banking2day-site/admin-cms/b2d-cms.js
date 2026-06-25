/* ============================================================
   Banking2Day CMS — browser data layer (talks to Supabase)
   ------------------------------------------------------------
   Load this on EVERY page, after the Supabase SDK:

     <script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
     <script src="b2d-cms.js"></script>

   Then everywhere you need data, call window.B2D.*  (see functions below).
   Fill in your project URL + anon key just below (Supabase Dashboard → Project Settings → API).
   ============================================================ */
(function () {
  // ---- 1. CONFIG : paste your own two values here -------------------
  const SUPABASE_URL  = "https://YOUR-PROJECT-ref.supabase.co";
  const SUPABASE_ANON = "YOUR-PUBLIC-ANON-KEY";
  // -------------------------------------------------------------------

  if (!window.supabase) {
    console.error("[B2D] Supabase SDK missing. Add the CDN <script> before b2d-cms.js");
    return;
  }
  const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON);

  const B2D = {
    sb,

    /* ---------------- AUTH (admin) ---------------- */
    async login(email, password) {
      const { data, error } = await sb.auth.signInWithPassword({ email, password });
      if (error) throw error;
      return data.user;
    },
    async logout() { await sb.auth.signOut(); },
    async currentUser() {
      const { data } = await sb.auth.getUser();
      return data.user || null;
    },
    onAuth(cb) { return sb.auth.onAuthStateChange((_e, s) => cb(s ? s.user : null)); },

    /* ---------------- PRODUCTS ---------------- */
    async getProducts(category) {
      let q = sb.from("products").select("*").order("sort_order");
      if (category) q = q.eq("category", category);
      const { data, error } = await q;
      if (error) throw error;
      return data;
    },
    async saveProduct(row) {                       // row with id => update, without => insert
      const { data, error } = await sb.from("products").upsert(row).select();
      if (error) throw error; return data[0];
    },
    async deleteProduct(id) {
      const { error } = await sb.from("products").delete().eq("id", id);
      if (error) throw error;
    },
    async setProductStatus(id, status) {
      const { error } = await sb.from("products").update({ status }).eq("id", id);
      if (error) throw error;
    },

    /* ---------------- ARTICLES ---------------- */
    async getArticles(opts = {}) {
      let q = sb.from("articles").select("*").order("created_at", { ascending: false });
      if (opts.status) q = q.eq("status", opts.status);
      const { data, error } = await q;
      if (error) throw error; return data;
    },
    async saveArticle(row) {
      if (row.status === "Published" && !row.published_at) row.published_at = new Date().toISOString();
      const { data, error } = await sb.from("articles").upsert(row).select();
      if (error) throw error; return data[0];
    },
    async deleteArticle(id) {
      const { error } = await sb.from("articles").delete().eq("id", id);
      if (error) throw error;
    },

    /* ---------------- PROMOTIONS ---------------- */
    async getPromotions(onlyEnabled) {
      let q = sb.from("promotions").select("*").order("sort_order");
      if (onlyEnabled) q = q.eq("enabled", true);
      const { data, error } = await q;
      if (error) throw error; return data;
    },
    async savePromotion(row) {
      const { data, error } = await sb.from("promotions").upsert(row).select();
      if (error) throw error; return data[0];
    },
    async deletePromotion(id) {
      const { error } = await sb.from("promotions").delete().eq("id", id);
      if (error) throw error;
    },

    /* ---------------- LEADS ---------------- */
    async submitLead(row) {                         // public — used by the apply form
      const { data, error } = await sb.from("leads").insert(row).select();
      if (error) throw error; return data[0];
    },
    async getLeads() {                              // admin only
      const { data, error } = await sb.from("leads").select("*").order("created_at", { ascending: false });
      if (error) throw error; return data;
    },
    async setLeadStatus(id, status) {
      const { error } = await sb.from("leads").update({ status }).eq("id", id);
      if (error) throw error;
    },

    /* ---------------- CREDIT CHECKS (free credit-score sign-ups) ---------------- */
    async submitCreditCheck(row) {                      // public — credit-score form
      const { data, error } = await sb.from("credit_checks").insert(row).select();
      if (error) throw error; return data[0];
    },
    async getCreditChecks() {                           // admin only
      const { data, error } = await sb.from("credit_checks").select("*").order("created_at", { ascending: false });
      if (error) throw error; return data;
    },
    async setCreditCheckStatus(id, status) {
      const { error } = await sb.from("credit_checks").update({ status }).eq("id", id);
      if (error) throw error;
    },

    /* ---------------- SUBSCRIBERS (newsletter) ---------------- */
    async subscribe(email, source = "footer") {        // public — newsletter form
      const { data, error } = await sb.from("subscribers")
        .upsert({ email, source, status: "Subscribed" }, { onConflict: "email" })
        .select();
      if (error) throw error; return data[0];
    },
    async getSubscribers() {                            // admin only
      const { data, error } = await sb.from("subscribers").select("*").order("created_at", { ascending: false });
      if (error) throw error; return data;
    },
    async setSubscriberStatus(id, status) {
      const { error } = await sb.from("subscribers").update({ status }).eq("id", id);
      if (error) throw error;
    },

    /* ---------------- SITE SETTINGS ---------------- */
    async getSettings() {
      const { data, error } = await sb.from("site_settings").select("*").order("sort_order");
      if (error) throw error; return data;
    },
    async setSetting(key, enabled) {
      const { error } = await sb.from("site_settings").update({ enabled }).eq("key", key);
      if (error) throw error;
    },

    /* ---------------- CALCULATOR DEFAULTS ---------------- */
    async getCalcDefault(key) {
      const { data, error } = await sb.from("calculator_defaults").select("*").eq("key", key).single();
      if (error) throw error; return data;
    },
    async getCalcDefaults() {
      const { data, error } = await sb.from("calculator_defaults").select("*");
      if (error) throw error; return data;
    },
    async saveCalcDefault(row) {
      row.updated_at = new Date().toISOString();
      const { data, error } = await sb.from("calculator_defaults").upsert(row).select();
      if (error) throw error; return data[0];
    },
  };

  window.B2D = B2D;
  console.log("[B2D] CMS data layer ready");
})();
