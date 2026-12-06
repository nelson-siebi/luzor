const TRACKS = {
  garage_studio: {
    title: "Garage 3D Studio — Shaders métallisés",
    img: "assets/media/garage_3d.webp",
    alt: "Showroom Garage 3D métallisé dans LUZOR",
  },
  douala_port: {
    title: "Port de Douala — Cameroun",
    img: "assets/media/start_grid.webp",
    alt: "Départ sur le circuit du Port de Douala dans LUZOR",
  },
  tokyo_neon: {
    title: "Tokyo Néon — Expressway",
    img: "assets/media/circuit_preview.webp",
    alt: "Aperçu du circuit nocturne Tokyo Néon dans LUZOR",
  },
  savane_nord: {
    title: "Savane du Nord — Grand Canyon",
    img: "assets/media/vehicles_lineup.webp",
    alt: "Voitures alignées sur le circuit Savane du Nord dans LUZOR",
  },
};

const MODES = {
  solo: {
    img: "assets/media/hero_modes.webp",
    title: "Menus fluides pilotables à 100 % à la manette",
    copy: "Enchaînez les courses rapides, le mode Carrière et le Contre-la-Montre avec qualité graphique adaptative (AUTO, LOW, MEDIUM, ULTRA).",
  },
  split: {
    img: "assets/media/garage_3d.webp",
    title: "Garage 3D & Multijoueur local jusqu'à 4 joueurs",
    copy: "Configurez vos manettes Xbox/PlayStation ou claviers J1/J2 et testez chaque bouton en direct avant de lancer la course.",
  },
  online: {
    img: "assets/media/online_lobby.webp",
    title: "Salons En Ligne temps réel (Web + PC)",
    copy: "Créez un salon public ou partagez un code privé à 4 caractères pour courir entre amis sur le relais WebSocket LUZOR.",
  },
};

// Real 8-car roster mirrored from scripts/data/car_database.gd
const CARS = [
  { id: "kora_swift", name: "Kora Swift", brand: "Kora Motors", cls: "C", speed: 5, accel: 6, handling: 8, nitro: 6, price: "Gratuit", color: "#db2429" },
  { id: "sahel_hatch_r", name: "Sahel Hatch R", brand: "Sahel Racing", cls: "C", speed: 6, accel: 7, handling: 7, nitro: 5, price: "8 000", color: "#148552" },
  { id: "baobab_street", name: "Baobab Street", brand: "Baobab Perf.", cls: "C", speed: 6, accel: 5, handling: 6, nitro: 5, price: "10 000", color: "#d67014" },
  { id: "neon_kaze_86", name: "Neon Kaze 86", brand: "Neon Kaze", cls: "C", speed: 7, accel: 6, handling: 8, nitro: 6, price: "15 000", color: "#1ab8e6" },
  { id: "vantor_gt_s", name: "Vantor GT-S", brand: "Vantor", cls: "B", speed: 8, accel: 7, handling: 6, nitro: 7, price: "30 000", color: "#1c1f24" },
  { id: "kora_thunder_v8", name: "Kora Thunder V8", brand: "Kora Motors", cls: "B", speed: 9, accel: 8, handling: 4, nitro: 6, price: "40 000", color: "#144dbd" },
  { id: "baobab_coupe_rs", name: "Baobab Coupé RS", brand: "Baobab Perf.", cls: "B", speed: 8, accel: 8, handling: 7, nitro: 6, price: "45 000", color: "#e07a0f" },
  { id: "neon_kaze_spectre", name: "Neon Kaze Spectre", brand: "Neon Kaze", cls: "B", speed: 8, accel: 7, handling: 8, nitro: 8, price: "50 000", color: "#d6dbe0" },
];

const API_BASE = window.LUZOR_API_BASE || "/api";

function renderCars(filter = "ALL") {
  const grid = document.getElementById("cars-grid");
  if (!grid) return;
  const list = filter === "ALL" ? CARS : CARS.filter((c) => c.cls === filter);
  grid.innerHTML = list
    .map(
      (c) => `
      <article class="car-card">
        <div class="car-head">
          <div>
            <h3 class="car-name">${c.name}</h3>
            <span class="car-brand">${c.brand} • Classe ${c.cls}</span>
          </div>
          <span class="car-swatch" style="background:${c.color}" title="Couleur d'usine"></span>
        </div>
        <div class="stat-row"><span>Vitesse</span><div class="stat-track"><div class="stat-fill" style="width:${c.speed * 10}%"></div></div><span class="mono">${c.speed}</span></div>
        <div class="stat-row"><span>Accél.</span><div class="stat-track"><div class="stat-fill" style="width:${c.accel * 10}%"></div></div><span class="mono">${c.accel}</span></div>
        <div class="stat-row"><span>Tenue</span><div class="stat-track"><div class="stat-fill" style="width:${c.handling * 10}%"></div></div><span class="mono">${c.handling}</span></div>
        <div class="stat-row"><span>Nitro</span><div class="stat-track"><div class="stat-fill" style="width:${c.nitro * 10}%"></div></div><span class="mono">${c.nitro}</span></div>
        <div style="margin-top:auto;padding-top:6px;border-top:1px solid var(--border);display:flex;justify-content:space-between;font-size:0.84rem;">
          <span style="color:var(--text-muted)">Garage</span>
          <strong class="mono">${c.price} ${c.price === "Gratuit" ? "" : "cr"}</strong>
        </div>
      </article>`
    )
    .join("");
}

function initTabs() {
  const heroImg = document.getElementById("circuit-hero-img");
  document.querySelectorAll(".stage-tab").forEach((btn) => {
    btn.addEventListener("click", () => {
      const info = TRACKS[btn.dataset.track];
      if (!info || !heroImg) return;
      document.querySelectorAll(".stage-tab").forEach((b) => b.setAttribute("aria-selected", "false"));
      btn.setAttribute("aria-selected", "true");
      heroImg.src = info.img;
      heroImg.alt = info.alt;
    });
  });

  const mImg = document.getElementById("mode-preview-img");
  const mTitle = document.getElementById("mode-preview-title");
  const mCopy = document.getElementById("mode-preview-copy");
  document.querySelectorAll(".mode-item").forEach((btn) => {
    btn.addEventListener("click", () => {
      const m = MODES[btn.dataset.mode];
      if (!m) return;
      document.querySelectorAll(".mode-item").forEach((b) => b.setAttribute("aria-current", "false"));
      btn.setAttribute("aria-current", "true");
      if (mImg) mImg.src = m.img;
      if (mTitle) mTitle.textContent = m.title;
      if (mCopy) mCopy.textContent = m.copy;
    });
  });

  document.querySelectorAll(".filter-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".filter-btn").forEach((b) => b.setAttribute("aria-pressed", "false"));
      btn.setAttribute("aria-pressed", "true");
      renderCars(btn.dataset.filter);
    });
  });
}

function initAuthModal() {
  const dlg = document.getElementById("auth-dialog");
  const msg = document.getElementById("auth-msg");
  const form = document.getElementById("auth-form");
  const submitBtn = document.getElementById("auth-submit-btn");
  const fUser = document.getElementById("field-username");
  const fPass = document.getElementById("field-password");
  const fCode = document.getElementById("field-code");
  let mode = "login";
  let pendingVerify = false;

  const setMode = (next) => {
    mode = next;
    pendingVerify = false;
    msg.textContent = "";
    msg.className = "form-msg";
    document.querySelectorAll(".auth-tab").forEach((t) => {
      t.setAttribute("aria-pressed", t.dataset.authTab === mode ? "true" : "false");
    });
    fUser.style.display = mode === "register" ? "flex" : "none";
    fPass.style.display = mode === "reset" && !pendingVerify ? "none" : "flex";
    fCode.style.display = pendingVerify ? "flex" : "none";
    submitBtn.textContent = mode === "login" ? "Se connecter" : mode === "register" ? "Créer mon compte" : "Envoyer le code";
  };

  document.querySelectorAll(".auth-tab").forEach((t) => t.addEventListener("click", () => setMode(t.dataset.authTab)));

  ["open-auth-btn", "hero-account-btn", "card-auth-btn"].forEach((id) => {
    const el = document.getElementById(id);
    if (el && dlg) {
      el.addEventListener("click", () => {
        setMode(id === "hero-account-btn" ? "register" : "login");
        dlg.showModal();
      });
    }
  });

  const closeBtn = document.getElementById("close-auth-btn");
  if (closeBtn && dlg) closeBtn.addEventListener("click", () => dlg.close());

  if (form) {
    form.addEventListener("submit", async (e) => {
      e.preventDefault();
      msg.className = "form-msg";
      msg.textContent = "Connexion au serveur LUZOR...";
      const email = document.getElementById("auth-email").value.trim();
      const password = document.getElementById("auth-password").value;
      const username = document.getElementById("auth-username").value.trim();
      const code = document.getElementById("auth-code").value.trim();

      try {
        let endpoint = "/auth/login";
        let payload = { email, password };
        if (mode === "register" && !pendingVerify) {
          endpoint = "/auth/register";
          payload = { email, password, username };
        } else if (mode === "register" && pendingVerify) {
          endpoint = "/auth/verify-email";
          payload = { email, code };
        } else if (mode === "reset" && !pendingVerify) {
          endpoint = "/auth/forgot-password";
          payload = { email };
        } else if (mode === "reset" && pendingVerify) {
          endpoint = "/auth/reset-password";
          payload = { email, code, new_password: password };
        }

        const res = await fetch(`${API_BASE}${endpoint}`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        });
        const data = await res.json().catch(() => ({}));
        if (!res.ok) {
          throw new Error(data.detail || data.error || `Erreur serveur (${res.status})`);
        }
        if ((mode === "register" || mode === "reset") && !pendingVerify) {
          pendingVerify = true;
          fCode.style.display = "flex";
          fPass.style.display = mode === "reset" ? "flex" : "none";
          submitBtn.textContent = mode === "register" ? "Valider le code" : "Réinitialiser";
          msg.className = "form-msg ok";
          msg.textContent = data.message || "Code envoyé par email (Neutideus). Vérifiez votre boîte.";
          return;
        }
        if (data.access_token) {
          localStorage.setItem("luzor_token", data.access_token);
          if (data.user) localStorage.setItem("luzor_user", JSON.stringify(data.user));
          refreshPilotSummary();
        }
        msg.className = "form-msg ok";
        msg.textContent = data.message || "Opération réussie.";
        setTimeout(() => dlg.close(), 900);
      } catch (err) {
        msg.className = "form-msg err";
        msg.textContent = err.message || "API backend non démarrée sur ce poste.";
      }
    });
  }
}

function refreshPilotSummary() {
  const box = document.getElementById("pilot-summary");
  const raw = localStorage.getItem("luzor_user");
  if (!box || !raw) return;
  try {
    const u = JSON.parse(raw);
    box.innerHTML = `Connecté en tant que <strong style="color:var(--text)">${u.username || u.email}</strong> • Niveau <span class="mono">${u.level || 1}</span> • Solde <span class="mono">${u.coins || 0} cr</span>`;
  } catch {}
}

async function loadLiveStats() {
  try {
    const hRes = await fetch("/health");
    if (hRes.ok) {
      const h = await hRes.json();
      const el = document.getElementById("server-status-val");
      if (el && h && h.ok) {
        el.textContent = `${h.rooms || 0} salon(s) • ${h.players || 0} joueur(s)`;
      }
    }
  } catch {}
  try {
    const res = await fetch(`${API_BASE}/leaderboard`);
    if (!res.ok) return;
    const rows = await res.json();
    const tbody = document.getElementById("leaderboard-body");
    if (Array.isArray(rows) && rows.length > 0 && tbody) {
      tbody.innerHTML = rows
        .map(
          (r, i) => `
          <tr>
            <td class="mono">${String(i + 1).padStart(2, "0")}</td>
            <td>${r.username}</td>
            <td>${r.track || "Douala"}</td>
            <td class="mono">${r.best_time || "--:--"}</td>
            <td class="mono">${r.wins || 0}</td>
          </tr>`
        )
        .join("");
    }
  } catch {}
}

renderCars("ALL");
initTabs();
initAuthModal();
refreshPilotSummary();
loadLiveStats();
