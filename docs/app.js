// ============================================================================
// EDIT HERE: prices and contacts shown on the site.
// The prices below are EXAMPLES to start from, not market research.
// Set your own before publishing.
// ============================================================================
const PRICING = {
  perStudent: 1.9,      // R$ per student per month
  minimumMonthly: 390,  // R$ per month, for small schools
  setupFee: 1200,       // R$ once: import students, set up the rules, training
  annualMonthsFree: 2,  // paying for the year: this many months free
};

const CONTACT = {
  email: "",     // e.g. "contato@conduta.com.br"
  whatsapp: "",  // digits only, with country and area code, e.g. "5567999999999"
};
// ============================================================================

const brl = new Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL" });
const num = new Intl.NumberFormat("pt-BR", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
const $ = (id) => document.getElementById(id);
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

// ---------------------------------------------------------------------------
// Hero demo: record as the monitor, approve as the commander.
// Same rules as the app: start at 10, only approved records count, 0 to 10.
// ---------------------------------------------------------------------------
const demo = { score: 10, shown: 10, nextId: 1 };

function band(score) { return score >= 9 ? "high" : score >= 7 ? "mid" : "low"; }
function signed(pts) { return (pts > 0 ? "+" : "−") + num.format(Math.abs(pts)); }

function paintScore(value) {
  $("nota").textContent = num.format(value);
  $("nota").dataset.band = band(value);
}

function moveScore(target) {
  $("marca").style.left = `${target * 10}%`;
  const from = demo.shown;
  demo.shown = target;
  if (reducedMotion) return paintScore(target);
  const start = performance.now();
  const step = (now) => {
    const t = Math.min(1, (now - start) / 700);
    const eased = 1 - Math.pow(1 - t, 3);
    paintScore(from + (target - from) * eased);
    if (t < 1) requestAnimationFrame(step);
  };
  requestAnimationFrame(step);
}

// On small screens the score can be above the fold: bring it into view first,
// so the visitor sees it change.
function showScoreThen(callback) {
  const box = document.querySelector(".nota").getBoundingClientRect();
  const headerBottom = document.querySelector(".bar").getBoundingClientRect().bottom;
  if (box.top >= headerBottom && box.bottom <= window.innerHeight) return callback();
  window.scrollBy({ top: box.top - headerBottom - 16, behavior: reducedMotion ? "auto" : "smooth" });
  setTimeout(callback, reducedMotion ? 0 : 450);
}

function line(text, pts, cls) {
  const li = document.createElement("li");
  if (cls) li.className = cls;
  const label = document.createElement("span");
  label.textContent = text;
  const value = document.createElement("span");
  value.className = "pts";
  value.textContent = signed(pts);
  value.style.color = pts > 0 ? "var(--high-text)" : "var(--low-text)";
  li.append(label, value);
  return li;
}

function addToHistory(item, status) {
  const note = status === "aprovado" ? "" : " (recusado)";
  const li = line(`${item.code} ${item.desc}${note}`, item.pts, `entrou ${status}`);
  $("historico").prepend(li);
  while ($("historico").children.length > 3) $("historico").lastElementChild.remove();
  $("historico-box").hidden = false;
}

function register(button) {
  const item = { id: demo.nextId++, code: button.dataset.code, desc: button.dataset.desc, pts: parseFloat(button.dataset.pts) };
  const li = line(`${item.code} ${item.desc}`, item.pts, "entrou");
  const value = li.querySelector(".pts");
  const actions = document.createElement("span");
  actions.className = "lista__acoes";
  const ok = document.createElement("button");
  ok.type = "button"; ok.className = "lista__ok"; ok.textContent = "Aprovar";
  ok.setAttribute("aria-label", `Aprovar ${item.code} ${item.desc}`);
  const no = document.createElement("button");
  no.type = "button"; no.className = "lista__no"; no.textContent = "Recusar";
  no.setAttribute("aria-label", `Recusar ${item.code} ${item.desc}`);
  actions.append(ok, no);
  value.after(actions);

  const finish = (approved) => {
    li.remove();
    if ($("pendentes").children.length === 0) $("pendentes-box").hidden = true;
    addToHistory(item, approved ? "aprovado" : "recusado");
    if (approved) {
      demo.score = Math.min(10, Math.max(0, Math.round((demo.score + item.pts) * 100) / 100));
      showScoreThen(() => moveScore(demo.score));
    }
    const next = $("pendentes").querySelector(".lista__ok") || $("itens").querySelector("button");
    next.focus({ preventScroll: true });
  };
  ok.addEventListener("click", () => finish(true));
  no.addEventListener("click", () => finish(false));

  $("pendentes").append(li);
  $("pendentes-box").hidden = false;
  ok.focus({ preventScroll: true });
}

function resetDemo() {
  demo.score = 10;
  $("pendentes").replaceChildren();
  $("historico").replaceChildren();
  $("pendentes-box").hidden = true;
  $("historico-box").hidden = true;
  moveScore(10);
}

function setupDemo() {
  $("itens").querySelectorAll("button").forEach((b) => b.addEventListener("click", () => register(b)));
  $("reset").addEventListener("click", resetDemo);
  paintScore(10);
}

// ---------------------------------------------------------------------------
// Price simulator
// ---------------------------------------------------------------------------
function quote(students, plan) {
  const base = Math.max(PRICING.minimumMonthly, students * PRICING.perStudent);
  const monthly = plan === "anual" ? base * (12 - PRICING.annualMonthsFree) / 12 : base;
  return { monthly, perStudent: monthly / students, firstYear: monthly * 12 + PRICING.setupFee };
}

function render() {
  const students = Math.min(10000, Math.max(1, parseInt($("alunos").value, 10) || 1));
  const plan = document.querySelector("input[name=plano]:checked").value;
  const q = quote(students, plan);
  $("mensal").textContent = brl.format(q.monthly);
  $("por-aluno").textContent = brl.format(q.perStudent);
  $("implantacao").textContent = brl.format(PRICING.setupFee);
  $("primeiro-ano").textContent = brl.format(q.firstYear);
}

function setupSimulator() {
  const pct = Math.round((PRICING.annualMonthsFree / 12) * 100);
  $("anual-desconto").textContent = PRICING.annualMonthsFree ? `${PRICING.annualMonthsFree} meses grátis` : "";
  $("sim-note").textContent =
    `Valores de referência: ${brl.format(PRICING.perStudent)} por aluno por mês, com mínimo de ${brl.format(PRICING.minimumMonthly)} por mês` +
    (PRICING.annualMonthsFree ? `. No pagamento anual, ${pct}% de desconto` : "") +
    ". Escolas públicas recebem proposta formal, com nota fiscal, de acordo com as regras de compra do órgão.";
  $("alunos-range").addEventListener("input", () => { $("alunos").value = $("alunos-range").value; render(); });
  $("alunos").addEventListener("input", () => {
    const n = parseInt($("alunos").value, 10);
    if (n) $("alunos-range").value = Math.min(2000, Math.max(50, n));
    render();
  });
  document.querySelectorAll("input[name=plano]").forEach((r) => r.addEventListener("change", render));
  $("simulador").addEventListener("submit", (e) => e.preventDefault());
  render();
}

// ---------------------------------------------------------------------------
// Contact buttons, built from CONTACT above.
// ---------------------------------------------------------------------------
function setupContact() {
  const box = $("contact-actions");
  const link = (cls, href, text) => {
    const a = document.createElement("a");
    a.className = `btn ${cls}`; a.href = href; a.textContent = text;
    if (href.startsWith("http")) a.rel = "noopener";
    box.append(a);
  };
  if (CONTACT.email) {
    link("btn--white", `mailto:${CONTACT.email}?subject=${encodeURIComponent("Conduta para a minha escola")}`, "Enviar e-mail");
  }
  if (CONTACT.whatsapp) {
    link("btn--ghost", `https://wa.me/${CONTACT.whatsapp}?text=${encodeURIComponent("Olá! Quero conhecer o Conduta para a minha escola.")}`, "Conversar no WhatsApp");
  }
  if (!CONTACT.email && !CONTACT.whatsapp) {
    const p = document.createElement("p");
    p.className = "contato__pendente";
    p.textContent = "Contato: em breve.";
    box.after(p);
  }
}

// Shows the video section only when assets/conduta-demo.mp4 exists.
function setupVideo() {
  const video = document.querySelector("#video video");
  video.addEventListener("loadedmetadata", () => { $("video").hidden = false; });
  video.load();
}

$("ano").textContent = new Date().getFullYear();
setupDemo();
setupSimulator();
setupContact();
setupVideo();
