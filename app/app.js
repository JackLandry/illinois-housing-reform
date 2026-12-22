// Draws the three views and handles clicks. Arithmetic lives in model.js; numbers and wording live in data.js.
const { baseline: BASE_NOW, scenarios: ALL, timing: TIMING, markets: MARKETS } = APP_DATA;
// The building market applies to every page. Each preset has its own baseline; model.js scales every reform by type.
function baseFor(id) {
  const p = MARKETS.find(m => m.id === id), b = p.baseline;
  return { ...BASE_NOW, permits: b.gross_permits, perYear: b.gross_permits / 5,
    completions: b.completions, finished: b.net_finished, market: p };
}
let market = APP_DATA.centralMarket, BASE = baseFor(market);
const marketNow = () => MARKETS.find(m => m.id === market), inMarket = () => market !== APP_DATA.centralMarket;
const setMarket = id => {
  const preset = MARKETS.find(m => m.id === id);
  if (preset) { market = preset.id; BASE = baseFor(market); }
};
const marketQuery = () => inMarket() ? `market=${market}` : "";
const withMarket = (hash, q = "") => { const parts = [q, marketQuery()].filter(Boolean).join("&"); return parts ? `${hash}?${parts}` : hash; };
const $ = (q, el = document) => el.querySelector(q), $$ = (q, el = document) => [...el.querySelectorAll(q)];
const num = x => Math.round(x).toLocaleString("en-US"), about = x => num(Model.roundish(x));
const pct = x => (100 * x).toFixed(x < .01 ? 2 : 1) + "%";
const settings = Object.fromEntries(ALL.map(s => [s.id, Model.defaults(s)]));   // remembered while moving between views
// Changed assumptions and the building market are also kept in this browser, so they survive a reload or a later visit.
const STORE = "il-housing-settings";
function save() {
  const kept = Object.fromEntries(ALL.filter(changed).map(s => [s.id, Object.fromEntries(Model.controls(s).filter(c => settings[s.id][c.id] !== c.value).map(c => [c.id, settings[s.id][c.id]]))]));
  try { localStorage.setItem(STORE, JSON.stringify({ market, settings: kept })); } catch { /* storage blocked: settings last until reload */ }
}
function restore() {
  try {
    const saved = JSON.parse(localStorage.getItem(STORE));
    setMarket(saved.market);
    ALL.forEach(s => settings[s.id] = Model.clean(s, saved.settings[s.id] ?? {}));
  } catch { /* nothing usable saved: keep the defaults */ }
}
const customised = () => inMarket() || ALL.some(changed);
// Headline: net homes finished by year five.
const est = s => Model.estimate(s, settings[s.id], BASE);
const changed = s => Model.controls(s).some(c => settings[s.id][c.id] !== c.value);
// A second benchmark shown beside the estimate, unless the reader has already chosen it.
const beside = s => { const b = s.beside, v = settings[s.id]; return !b || Object.entries(b.set).every(([k, x]) => v[k] === x) ? "" : `${b.text}, it would be about ${about(Model.finished(s, { ...v, ...b.set }, BASE))} homes finished.`; };
const done = s => Model.finished(s, settings[s.id], BASE);
const tag = s => s.status === "placeholder" ? ' <span class="tag">placeholder</span>' : "";
const show = (c, v) => c.options ? c.options.find(o => o.id === v).label : c.prefix === "$" ? `$${num(v)}` : `${c.prefix ?? ""}${Number(v).toFixed(c.digits)}${c.unit ?? ""}`;

// ---- range bars: the filled bar is the central estimate, the line the low-to-high range, all on one shared scale ----
function scale(maxHigh) {
  const max = Math.max(1, maxHigh), step = 10 ** Math.floor(Math.log10(max)) / 2, limit = Math.ceil(max / step) * step;
  const tick = limit / step > 6 ? step * 2 : step;   // gridlines every step, or every two steps when that would crowd the axis
  const ticks = Array.from({ length: Math.floor(limit / tick) + 1 }, (_, i) => i * tick), at = value => 100 * value / limit;
  const grid = ticks.slice(1, -1).map(t => `<i style="left:${at(t)}%"></i>`).join("");
  return {
    axis: `<div class="axis" aria-hidden="true"><span></span><div>${ticks.map((t, i) => `<span style="left:${at(t)}%">${num(t)}${i === ticks.length - 1 ? " homes" : ""}</span>`).join("")}</div><span></span></div>`,
    bar: (e, label) => `<div class="bar-track" role="img" aria-label="${label}" data-tip="${label}">${grid}<span class="bar-mid" style="width:${at(e.mid)}%"></span>${e.low === e.high ? "" : `<span class="bar-range" style="left:${at(e.low)}%;width:${at(e.high - e.low)}%"></span>`}</div>`
  };
}

// The building-market choice, shown on Compare and on each reform's page.
const marketPicker = () => `<details class="market"><summary><span class="soft">Assumes the building market over the next five years (2027–31) is like <strong>${marketNow().label}</strong> (${marketNow().window}).</span> <span class="change">Change</span></summary>
  <div class="seg">${MARKETS.map(m => `<label><input type="radio" name="market" value="${m.id}" ${m.id === market ? "checked" : ""}><span>${m.label}<small>${m.window}</small></span></label>`).join("")}</div>
  <p class="soft">Single-family building at ${Math.round(100 * marketNow().single)}% and apartment building at ${Math.round(100 * marketNow().multi)}% of today’s pace, estimated from historical Illinois building permit data.</p></details>`;
// Some versions of a law have no tested range; say so instead of printing the same number twice.
const span = e => e.low === e.high ? "No range tested for this version" : `Could range from ${about(e.low)} to ${about(e.high)}`;
// Say what would have to be true to land at each end. Skip an end the reader's own settings already reach or pass.
function rangeText(s, v, e) {
  if (e.low === e.high) return "No range tested for this version.";
  const { low, high } = Model.rangeFor(s, v), end = (when, n) => `${when}, it would be closer to <strong>${about(n)}</strong>.`;
  return [about(e.low) !== about(e.mid) && end(low, e.low), about(e.high) !== about(e.mid) && end(high, e.high)].filter(Boolean).join(" ");
}

// ---- Compare ----
function compare() {
  const compareSettings = s => s.id === "parking" ? { ...settings[s.id], start: "current" } : settings[s.id];
  const ranked = ALL.map(s => ({ s, v: compareSettings(s), e: Model.estimate(s, compareSettings(s), BASE) })).sort((a, b) => b.e.mid - a.e.mid), real = ranked.filter(r => r.s.status === "model"), unmodeled = ranked.filter(r => r.s.status !== "model");
  const parking = ranked.find(r => r.s.id === "parking"), alt = parking && { ...parking.v, start: "nolaw" }, altE = alt && Model.estimate(parking.s, alt, BASE);
  const sc = scale(Math.max(...ranked.map(r => r.e.high), altE?.high ?? 0));
  const list = rows => `<ul class="rows">${rows.map(({ s, v, e }) => `<li class="row"><div><h3><a href="${exploreLink(s, v)}">${s.name}</a>${tag(s)}</h3><p class="soft">${s.id === "middle" ? "Allow " + show(s.law[0], v.size) + " in buildings of up to three stories on lots currently limited to one home." : s.short}${s.id === "parking" ? " Ending the requirements that remain today." : ""}${Model.controls(s).some(c => v[c.id] !== c.value) ? " <strong>Using your settings.</strong>" : ""}</p></div>
      ${sc.bar(e, `${s.name}: about ${about(e.mid)} homes finished by year five. ${span(e)}.`)}
      <div><div class="num">${about(e.mid)}</div><p class="soft">homes finished by year five<br>${span(e)}</p><p class="more">${pct(e.pct)} more than with no reform</p>${beside(s) ? `<p class="soft">${beside(s)}</p>` : ""}</div>
      ${s.id === "parking" ? parkingAlternative(s, alt, altE, sc) : ""}</li>`).join("")}</ul>`;
  return `<div class="hero"><div class="wrap">
    <div class="hero-top"><h1>With no law change, Illinois would add about ${about(BASE.finished)} homes over the next five years. Which reforms would add more?</h1>
    ${marketPicker()}
    ${customised() ? '<div class="yours"><span>Showing your settings, not our central estimates.</span> <button data-do="resetall">Reset to central estimates</button></div>' : ""}</div></div></div>
  <section class="block wrap"><h2>Homes each reform would add</h2>
    <p>Extra net homes finished by year five, compared with about ${about(BASE.finished)} homes with no reform${inMarket() ? ` in a market like ${marketNow().window}` : ""}. The bar shows our main estimate. The line shows what we think is a reasonable range of uncertainty, found by changing key assumption(s) for each reform, such as how strongly builders respond to a fee cut or how common ADUs become. Pushing assumptions much further in favor of or against new housing could give a result outside the line.</p>
    ${sc.axis}
    ${list(real)}${unmodeled.length ? `<div class="draft-head"><h3>Not modeled yet</h3><p>These rows use made-up numbers to show the layout.</p></div>${list(unmodeled).replace('class="rows"', 'class="rows draft"')}` : ""}
    <p><strong>Don’t add these results together.</strong> Each reform was modeled on its own. Some homes would be counted twice, mainly because the fee cut applies to every new home, but reforms could also make each other work better, so the combined effect would be slightly smaller or larger than the sum.</p>    ${baselineMethod()}
    ${resultsTable()}
    ${customised() ? '<div class="btns"><button data-do="resetall">Reset to central estimates</button></div>' : ""}</section>`;
}
function parkingAlternative(s, alternative, e, sc) {
  return `<div class="parking-alternative">
    <div><h4><a href="${exploreLink(s, alternative)}">Without 2026 state parking minimum reform law</a></h4><p class="soft">Alternative baseline assuming no statewide law relaxing parking minimums passed in 2026.</p></div>
    ${sc.bar(e, `Without the 2026 state law: about ${about(e.mid)} homes finished by year five. ${span(e)}.`)}
    <div><div class="num">${about(e.mid)}</div><p class="soft">homes finished by year five<br>${span(e)}</p></div></div>`;
}
// ---- Explore ----
// Some explanations differ by policy, so update() redraws them when the policy changes.
const whyText = (s, v) => (Array.isArray(s.why) ? s.why : s.why[v[s.law[0].id]]).map(p => `<p>${p}</p>`).join("");
function explore(s) {
  const v = settings[s.id], law = s.law[0];
  const policy = s.id === "fees" ? feePolicy(s, v) : `<span class="pick">${law.options.length > 1
    ? `<select data-c="${law.id}" aria-label="${law.label}">${law.options.map(o => `<option value="${o.id}" ${o.id === v[law.id] ? "selected" : ""}>${o.label}</option>`).join("")}</select>` : law.options[0].label}${s.sentence[1] ? "</span> " + s.sentence[1] : "</span>"}`;
  return `<div class="hero explore-hero"><div class="wrap"><div class="picker" role="navigation" aria-label="Choose a reform">${ALL.map(x => `<a href="#explore/${x.id}" ${x === s ? 'aria-current="page"' : ""}>${x.name}</a>`).join("")}</div>
    <h1 class="sentence">${s.sentence[0]} ${policy}, we estimate it would add <output id="big"></output> <span id="unit">homes, finished by the end of year five</span>.</h1>
    <p id="range" aria-live="polite"></p>${s.id === "fees" ? "" : '<p class="soft" id="lawnote"></p>'}${marketPicker()}</div></div>
  <div class="stay" aria-hidden="true"><div class="wrap"><strong id="stay"></strong> <span id="stayrange"></span></div></div>
  ${s.define ? definition(s.define) : ""}
  ${s.id === "middle" ? '<section class="block wrap"><h2>Two, four or six homes per lot?</h2><div id="limits-compare"></div></section>' : ""}
  <section class="block wrap rail"><div>${s.id !== "fees" && s.law.length > 1 ? `<h2>Change the policy</h2>${s.law.slice(1).map(c => control(c, v[c.id])).join("")}` : ""}<h2>Change the assumptions</h2>
      ${s.id === "tod" ? `
      <section class="assumption-group"><h3>Where the law applies</h3>${s.assumptions.filter(c => c.id === "hubs" || c.id === "commute").map(c => control(c, v[c.id])).join("")}</section>
      <section class="assumption-group">${lawToggle(s, v)}</section>
      <section class="assumption-group"><h3>Building response assumptions</h3>${s.assumptions.filter(c => c.id === "effect" || c.id === "carry" || c.id === "pace").map(c => control(c, v[c.id])).join("")}</section>`
    : Model.assumptionControls(s).map(c => c.id === "start" ? lawToggle(s, v) : control(c, v[c.id])).join("")}
      <div class="btns"><button data-do="reset">Reset to central estimate</button><button data-do="share">Copy link to these settings</button></div></div>
    <aside class="panel"><div class="chart"><h2>How assumptions affect the result</h2><p>Each bar shows how far the result moves when one assumption goes from its lowest to its highest value, with the others at their central values. The dark line is the result with the currently selected settings. It is the same in every row and can fall outside a bar once you change other assumptions.</p><div id="drivers"></div><p class="soft" id="drivers-off" hidden></p></div>
      ${s.why ? `<section class="block"><h2>Why our central estimate is this size</h2><p class="soft">This explains the result with our central settings and today’s building market. It doesn’t update when you change the assumptions.</p><div id="why"></div><div class="weak"><h3>Biggest weakness</h3><p>${s.weak}</p></div></section>` : ""}
    </aside></section>
  <section class="block wrap read"><div id="steps"></div>
      ${s.cannot ? `<div class="limits"><h2>What this can’t tell you</h2><ul>${s.cannot.map(([a, b]) => `<li><strong>${a}</strong> ${b}</li>`).join("")}</ul></div>` : ""}</section>`;
}
// Missing Middle: the three legal limits side by side, all under the reader's current assumptions and building market.
function limitsCompare(s, v) {
  const rows = s.law[0].options.map(o => ({ id: o.id, label: { 2: "Up to two homes (duplexes)", 4: "Up to four homes", 6: "Up to six homes" }[o.id], n: Model.finished(s, { ...v, size: o.id }, BASE) }));
  const six = rows.at(-1).n, four = rows[1].n, share = n => `${Math.round(100 * n / six)}%`, max = Math.max(1, ...rows.map(r => r.n));
  return `<p>Extra net homes finished by the end of year five (2031) under each limit, using your current assumptions and building market.${six > 0 ? ` <strong>A limit of four homes gives ${share(four)} of the gain from six.</strong>` : ""}</p>
    <ul class="limit-cols">${rows.map(r => `<li${r.id === v.size ? ' class="on"' : ""}><h3>${r.label}</h3><div class="num">${num(r.n)}</div><p class="soft">homes${six > 0 ? ` · ${share(r.n)} of the six-home gain` : ""}${r.id === v.size ? "<br>Shown in the headline" : ""}</p><div class="meter" aria-hidden="true"><i style="width:${100 * Math.max(0, r.n) / max}%"></i></div></li>`).join("")}</ul>`;
}
function feePolicy(s, v) {
  const input = id => { const c = s.law.find(c => c.id === id);
    const value = id === "fee" ? num(v[id]) : v[id];
    return `<span class="fee-field"><span class="fee-width" aria-hidden="true">${value}</span><input type="${id === "fee" ? "text" : "number"}" inputmode="numeric" required id="c-${id}" data-c="${id}" aria-label="${c.label}" title="${c.help}" min="${c.min}" max="${c.max}" step="${c.step}" value="${value}"></span>`; };
  return `<span class="pick">by <span class="fee-edit">${input("cut")}%</span></span> <span class="pick">from <span class="fee-edit">$${input("fee")}</span></span> <span class="pick">to $<span id="fee-after"></span></span>`;
}
function editFeePolicy(input, commit = false) {
  if (current.id !== "fees" || !["fee", "cut"].includes(input.dataset.c)) return false;
  const c = current.law.find(c => c.id === input.dataset.c), value = Number(input.value.replaceAll(",", ""));
  input.setCustomValidity("");
  if (c.id === "fee" && (!/^(?:\d+|\d{1,3}(?:,\d{3})+)$/.test(input.value) || value < c.min || value > c.max || value % c.step !== 0))
    input.setCustomValidity("Enter a fee from $0 to $50,000, in $1,000 increments.");
  input.previousElementSibling.textContent = input.value || "0";
  if (!input.validity.valid) { input.reportValidity(); return true; }
  settings[current.id][c.id] = value;
  if (commit && c.id === "fee") input.value = num(value);
  input.previousElementSibling.textContent = input.value;
  update(current);
  return true;
}
const definition = d => `<section class="block wrap"><h2>${d.title}</h2>${d.intro ? `<p>${d.intro}</p>` : ""}
  <ul class="plain">${d.rows.map(label => `<li>${label}</li>`).join("")}</ul>
  ${d.after ? `<p class="footnote soft">${d.after}</p>` : ""}${d.more.map(([a, b]) => `<details class="method"><summary>${a}</summary><p>${b}</p></details>`).join("")}</section>`;
function lawToggle(s, v) {
  const c = s.law[0], parking = s.id === "parking";
  const labels = { current: "With the law", nolaw: "Without the law" };
  return `<fieldset class="ctl law-toggle"><legend>${parking ? "2026 state parking law" : "Allowed building height in transit-served areas"}</legend>
    ${parking ? `<p>${c.help}</p>` : ""}
    <div class="seg">${c.options.map(o => `<label><input type="radio" name="${s.id}-${c.id}" data-c="${c.id}" value="${o.id}" ${o.id === v[c.id] ? "checked" : ""}><span>${parking ? labels[o.id] : o.label[0].toUpperCase() + o.label.slice(1)}</span></label>`).join("")}</div></fieldset>`;
}
function parkingChart(curve) {
  const spaces = d => 100 * (1 - Model.parkingCut(curve, d));
  const x = d => 32 + (d - 50) * 6;
  const y = n => 20 + (100 - n) * 2.6;
  const path = Array.from({ length: 101 }, (_, i) => {
    const d = 50 + i / 2;
    return x(d) + "," + y(spaces(d)).toFixed(2);
  }).join(" ");
  const example = `If 70% of commuters drive, builders provide about ${Math.round(spaces(70))} spaces. If 90% drive, they provide about ${Math.round(spaces(90))}.`;
  return `<strong>Spaces built for a project that requires 100 today</strong>
    <div class="parking-key"><span>With minimum</span><span>Without minimum</span></div>
    <svg viewBox="0 0 352 178" role="img" aria-label="Estimated parking by share of commuters who drive. With the minimum, builders provide 100 spaces. ${example}">
      <rect x="${x(88)}" y="10" width="72" height="114" fill="var(--sky)"/>
      ${[60, 80, 100].map(n => `<text x="26" y="${y(n)+4}" text-anchor="end">${n}</text>
        <path d="M32 ${y(n)}H332" stroke="var(--line)"/>`).join("")}
      <polyline points="${path}" stroke="var(--link)" stroke-width="3" fill="none"/>
      <path d="M32 20H332" stroke="var(--ink)" stroke-width="2" stroke-dasharray="5 4"/>
      ${[50,60,70,80,90,100].map(d => `<text x="${x(d)}" y="143" text-anchor="middle">${d}%</text>`).join("")}
      <text x="182" y="168" text-anchor="middle">Share of commuters who drive to work</text>
    </svg>
    <p>${example}</p>
    <p>The seven cities we studied ranged from roughly 52% to 88% driving. Most of Illinois falls in the shaded area above 88%, where we have less evidence.</p>`;
}

// ADU permit rates in the places behind the estimate, against the Illinois rate the reader has chosen.
// The toggle switches between observed rates and each place's fitted pattern applied to Illinois neighborhoods. It changes the chart only.
let adjustPlaces = false;
function aduPlaces(s, v) {
  const { homes, scenarios, observed } = s.inputs, ca = observed.california, c = s.assumptions.find(c => c.id === "uptake");
  const chosen = 1e4 * scenarios[v.uptake].gross / homes, max = 30, at = x => 100 * x / max, one = x => x.toFixed(1), adj = adjustPlaces, band = adj ? ca.adjusted : ca;
  const caseName = { low: "Low", central: "Central", high: "High" }[v.uptake];
  const both = (seen, fitted) => `${one(seen)} observed, ${one(fitted)} adjusted to Illinois`;
  const rows = [...observed.places.map(p => { const [name, note] = c.places[p.place]; return { name, rate: adj ? p.adjusted : p.rate, tip: `${name}${note ? ` (${note})` : ""}: ${both(p.rate, p.adjusted)}. ${num(p.permits)} permits over ${p.years} years.` }; }),
    { name: "California (median)", rate: band.median, low: band.low, high: band.high, tip: `California, median of ${ca.markets} markets: ${both(ca.median, ca.adjusted.median)}. ${num(ca.permits)} permits, ${ca.from}–${ca.to}.` }].sort((a, b) => a.rate - b.rate);
  return `<div class="places-key"><span>${adj ? "ADU adoption rate in each place, adjusted to mirror Illinois conditions" : "Observed in each place"}</span><span>${caseName} Illinois ADU permit-rate estimate: ${one(chosen)}</span></div>
    <ul>${rows.map(r => `<li data-tip="${r.tip}"><span>${r.name}</span><div class="places-track" aria-hidden="true">${r.low === undefined ? "" : `<i style="left:${at(r.low)}%;width:${at(r.high - r.low)}%"></i>`}<b style="left:${at(chosen)}%"></b><em style="left:${at(r.rate)}%"></em></div><span>${one(r.rate)}</span></li>`).join("")}</ul>
    <div class="places-axis" aria-hidden="true"><div>${[0, 5, 10, 15, 20, 25, 30].map(t => `<span style="left:${at(t)}%">${t}</span>`).join("")}</div></div>
    ${adj ? `<p>Dots are model estimates of the rate if Illinois neighborhoods followed each place’s pattern. They account for home values, ownership, detached housing, education, housing age and car access.</p>`
    : ""}`;
}

// Explainers that quote results are functions, so their numbers come from the model and cannot go stale. They receive
// at(settings): homes finished by year five in today's market, with every other setting at its central value.
function explainer(c) {
  if (!c.more) return "";
  const s = current, at = set => about(Model.finished(s, { ...Model.defaults(s), ...set }));
  return `<details class="method"><summary>${c.moreTitle || "How we estimate this"}</summary>${typeof c.more === "function" ? c.more(at) : c.more}</details>`;
}
function control(c, v) {
  if (c.dropdown) return `<div class="ctl"><label for="c-${c.id}">${c.label}</label><p id="h-${c.id}">${c.help}</p>
    <select id="c-${c.id}" data-c="${c.id}" aria-describedby="h-${c.id}">${c.options.map(o =>
      `<option value="${o.id}" ${o.id === v ? "selected" : ""}>${o.label}</option>`).join("")}</select>${c.id === "commute" ? '<div id="tod-coverage" class="tod-coverage" aria-live="polite"></div>' : ""}${explainer(c)}</div>`;
  if (c.options) return `<fieldset class="ctl"><legend>${c.label}</legend><p>${c.help}</p>${c.id === "curve" ? '<div id="parking-chart"></div>' : ""}${c.places ? '<div class="places"><strong>ADU permits a year per 10,000 single-family homes</strong><label class="switch"><input type="checkbox" role="switch" id="adjust-places" ${adjustPlaces ? "checked" : ""}> Adjust local rates to reflect Illinois neighborhoods</label><div id="adu-places"></div></div>' : ""}${c.options.map(o =>
    `<label class="opt"><input type="radio" name="${c.id}" data-c="${c.id}" value="${o.id}" ${o.id === v ? "checked" : ""}> ${o.label}</label>`    ).join("")}${explainer(c)}</fieldset>`;
  return `<div class="ctl"><label for="c-${c.id}"><span>${c.label}</span><output id="o-${c.id}"></output></label><p id="h-${c.id}">${c.help}</p>
    <input type="range" id="c-${c.id}" data-c="${c.id}" aria-describedby="h-${c.id}" min="${c.min}" max="${c.max}" step="${c.step}" value="${v}">
    <div class="ends"><span>${show(c, c.min)}</span><span>${show(c, c.max)}</span></div>
    ${explainer(c)}</div>`;
}
function todCoverage(s, v) {
  const total = s.inputs.populationTotal;
  const area = s.inputs.scenarios[v.hubs][v.commute];
  const full = s.inputs.scenarios.include.off;
  if (!total || area.population === undefined) return "";
  const share = area.population / total, fullShare = full.population / total;
  const sharePct = (100 * share).toFixed(1), fullPct = (100 * fullShare).toFixed(1);
  const millions = x => (x / 1e6).toFixed(1);
  const narrowed = v.hubs !== "include" || v.commute !== "off";
  const barLabel = `${sharePct}% of Illinois’s population (about ${millions(area.population)} million of ${millions(total)} million residents) lives where the law applies.`;
  return `<div class="tod-cov-head"><span>Illinois residents living where the law applies</span><strong>${sharePct}%</strong></div>
    <div class="tod-cov-track" role="img" aria-label="${barLabel}" data-tip="${barLabel}">
      <span class="tod-cov-fill" style="width:${(100 * share).toFixed(2)}%"></span>
      ${narrowed ? `<b class="tod-cov-ref" style="left:${(100 * fullShare).toFixed(2)}%" title="Full footprint: ${fullPct}%"></b>` : ""}
    </div>
    <div class="tod-cov-axis" aria-hidden="true"><span>0%</span><span>50%</span><span>100%</span></div>
    <p class="tod-cov-note">About <strong>${millions(area.population)} million</strong> of ${millions(total)} million residents${narrowed ? ` (down from ${fullPct}% with bus crossings and no transit-use minimum)` : ""}.</p>`;
}
// Refreshes only the results, so a slider keeps focus while it moves.
function update(s) {
  const v = settings[s.id], e = est(s);
  if (s.why) $("#why").innerHTML = whyText(s, v);
  if (s.id === "parking") {
    $('select[data-c="start"]').value = v.start;
    $$('input[type="radio"][data-c="start"]').forEach(input => { input.checked = input.value === v.start; });
    const shares = [...new Set([0, 50, 100, v.limited])].sort((a, b) => a - b);
    $("#parking-limited-results").innerHTML = `<table>
      <caption>Net extra homes from the whole reform over five years, holding your other settings fixed</caption>
      <thead><tr><th scope="col">Share</th><th scope="col">Permitted</th><th scope="col">Finished</th></tr></thead>
      <tbody>${shares.map(limited => {
        const scenario = { ...v, limited };
        const share = limited === v.limited ? `<strong>${limited}% (selected)</strong>` : `${limited}%`;
        return `<tr><th scope="row">${share}</th><td>${num(Model.result(s, scenario, BASE))}</td><td>${num(Model.finished(s, scenario, BASE))}</td></tr>`;
      }).join("")}</tbody></table>`;
  }
  // The assumption bars hold every assumption at its central value, so only the result line moves when the reader changes one.
  // They depend on the policy and the building market alone.
  const central = { ...Model.defaults(s), ...Object.fromEntries(s.law.map(c => [c.id, v[c.id]])) }, d = Model.drivers(s, central, BASE);
  if (s.id === "middle") {
    $("#limits-compare").innerHTML = limitsCompare(s, v);
    const input = $("#c-premium");
    input.disabled = v.size === "2";
    input.closest(".ctl").hidden = input.disabled;
    if (input.disabled) d.splice(d.findIndex(x => x.control.id === "premium"), 1);
  }
  if (s.id === "tod") {
    $('select[data-c="density"]').value = v.density;
    $$('input[type="radio"][data-c="density"]').forEach(input => { input.checked = input.value === v.density; });
    const transitChoices = [];
    for (const hubs of ["include", "exclude"]) {
      const commuteControl = s.assumptions.find(c => c.id === "commute");
      for (const commute of commuteControl.options.map(o => o.id)) {
        transitChoices.push({
          setting: hubs === "include" ? "More inclusive" : "Less inclusive",
          detail: { hubs, commute },
          value: Model.finished(s, { ...central, hubs, commute }, BASE)
        });
      }
    }
    const ordered = transitChoices.sort((a, b) => a.value - b.value);
    const low = ordered[0], high = ordered.at(-1);
    const definition = {
        control: {
          label: "Inclusiveness of the transit definition",
          options: [
            { id: "Less inclusive", label: "Less inclusive" },
            { id: "More inclusive", label: "More inclusive" }
          ]
        },
        low: { setting: low.setting, value: low.value },
        high: { setting: high.setting, value: high.value }
      };
    const first = d.findIndex(x => x.control.id === "hubs");
    const remaining = d.filter(x => !["hubs", "commute"].includes(x.control.id));
    remaining.splice(first, 0, definition);
    d.splice(0, d.length, ...remaining);
  }
  const top = Math.max(...d.map(x => x.high.value)) * 1.1 || 1, off = e.mid > top;   // fixed scale: a result beyond it is held at the edge and explained
  $("#big").textContent = "about " + about(e.mid);
  const noHome = s.id === "adu" && v.added < 100;   // some ADUs are taken out because they add no home
  $("#stay").textContent = `About ${about(e.mid)} homes finished by year five${s.status === "placeholder" ? " (placeholder)" : ""}`; $("#stayrange").textContent = span(e);
  if (s.id === "parking") $("#parking-chart").innerHTML = parkingChart(v.curve);
  if (s.id === "adu") $("#adu-places").innerHTML = aduPlaces(s, v);
  if (s.id === "tod") $("#tod-coverage").innerHTML = todCoverage(s, v);
  const hypothetical = s.id === "parking" && v.start === "nolaw";
  $("#range").innerHTML = `${hypothetical ? "Compared with a hypothetical baseline where the state had not already removed most parking minimums in 2026." : `That is <strong>${pct(e.pct)}</strong> more than the ${about(BASE.finished)} homes Illinois would add with no reform${inMarket() ? `, in a building market like ${marketNow().window}` : ""}.`} ${rangeText(s, v, e)} ${beside(s)}${tag(s)}`;
  if (s.id === "fees") {
    $("#fee-after").textContent = num(v.fee * (1 - v.cut / 100));
  } else $("#lawnote").textContent = s.law[0].options.find(o => o.id === v[s.law[0].id])?.note ?? "";
  for (const c of Model.controls(s)) if (!c.options) { const out = $("#o-" + c.id); if (out) out.textContent = show(c, v[c.id]); $("#c-" + c.id).setAttribute("aria-valuetext", show(c, v[c.id])); }
  const drivers = $("#drivers"), barsFor = JSON.stringify([s.id, market, s.law.map(c => v[c.id])]);
  if (drivers.dataset.bars !== barsFor) { drivers.dataset.bars = barsFor; drivers.innerHTML = d.map(({ control: c, low, high }) => `<div class="drv" data-tip="${show(c, low.setting)}: about ${about(low.value)} homes finished. ${show(c, high.setting)}: about ${about(high.value)}.">
    <div class="lab"><span>${c.label}</span><strong>${low.value === high.value ? "no effect" : `${about(low.value)} to ${about(high.value)}`}</strong></div>
    <div class="track"><i style="left:${100 * low.value / top}%;width:${100 * (high.value - low.value) / top}%"></i><b></b></div></div>`).join(""); }
  $$(".track b", drivers).forEach(line => { line.style.left = `${Math.min(100, Math.max(0, 100 * e.mid / top))}%`; });
  $("#drivers-off").hidden = !off;
  $("#drivers-off").textContent = off ? `Your settings together give about ${about(e.mid)} homes, past the right edge of this chart. The line is held at the edge.` : "";
  const val = x => x.kind === "money" ? "$" + num(x.value) : x.kind === "percent" ? (x.value < .0095 ? (100 * x.value).toFixed(3) : (100 * x.value).toFixed(1)) + "%" : num(x.value);
  // The model's steps end in net permits; two more rows take them to the headline, homes finished by year five.
  const permitted = Model.result(s, v, BASE), built = done(s);
  const middle = s.id === "middle" ? Model.middleRun(s, v, BASE) : null;
  const rows = middle ? [
    { text: "Homes completed in multi-unit projects", value: middle.completed },
    { text: "Planned houses that would have finished", value: middle.forgone, op: "−" },
    { text: "Existing homes removed", value: middle.removed, op: "−" },
    { text: "Net additional homes by year five", value: built, op: "=" }
  ] : [...Model.steps(s, v, BASE).map(x => x.op === "=" ? { ...x, op: "=", sub: true } : x),
    { text: "Share of those finished by the end of year five", value: permitted > 0 ? built / permitted : 0, kind: "percent", op: "×" },
    { text: "Net homes finished by the end of year five", value: built, kind: "count", op: "=" }];
  $("#steps").innerHTML = `<div class="pair"><div id="arith"><h2>How we get the number</h2><table class="steps"><tbody>${rows.map(x => `<tr class="${x.op === "=" && !x.sub ? "total" : x.sub ? "sub" : x.context ? "ctx" : ""}"><td class="op">${x.op ?? ""}</td><td>${x.text}</td><td class="v">${val(x)}</td></tr>`).join("")}</tbody></table>
    <p class="soft">Headline numbers are rounded.</p></div><div id="yearly"></div></div>`;
  const run = Model.yearly(s, v, TIMING, BASE), sum = a => a.reduce((x, y) => x + y, 0);
  const how = s.id === "adu"
    ? `Permits follow the response speed chosen above. Permit-to-completion timing is estimated from a subset of cities with usable completion data.${noHome ? " Both columns leave out ADUs that add no home." : ""}`
    : s.id === "tod"
    ? `Permits follow the response speed chosen above. Each year’s permits are finished after the Census’s average Midwest building time for an apartment building (about ${Math.round(TIMING.multi.months)} months), and about ${Math.round(100 * TIMING.multi.ever)}% are ever built.`
    : s.id === "fees"
    ? `Permits follow the response speed chosen above. Each year’s permits are finished after the Census’s average Midwest building time (about ${Math.round(TIMING.one.months)} months for a single-family home, ${Math.round(TIMING.multi.months)} for a larger building), and about ${Math.round(100 * TIMING.multi.ever)}% of apartment permits are ever built.`
    : s.id === "parking"
    ? `Builders take time to respond. Homes from cheaper building follow the fee cut’s pace (full after about a year and a half); homes from room on the lot follow the transit pace (full by year five). Each year’s permits are finished after the Census’s average Midwest building time for their building size (about ${Math.round(TIMING.multi.months)} months for a large building).`
    : `A house takes about 9 months to finish and a multi-unit building about 17 months. We subtract demolished homes at permitting. Early years can show a loss while larger buildings are under construction.`;
  $("#yearly").innerHTML = `<h3>Year by year</h3><p>${how}</p>
    <table class="steps"><thead><tr><th>Year</th><th class="v">Net permits</th><th class="v">Net homes finished</th></tr></thead>
    <tbody>${run.permits.map((n, j) => `<tr><th scope="row">${j + 1}</th><td class="v">${num(n)}</td><td class="v">${num(run.finished[j])}</td></tr>`).join("")}
    <tr class="total"><th scope="row">Total</th><td class="v">${num(sum(run.permits))}</td><td class="v">${num(sum(run.finished))}</td></tr></tbody></table>`;
  if (middle) {
    const bars = (title, pairs) => {
      const max = Math.max(1, ...pairs.map(([, n]) => Math.abs(n)));
      return `<div><h3>${title}</h3>${pairs.map(([label, n]) =>
        `<div class="mm-line"><span>${label}</span><strong>${num(n)}</strong><div aria-hidden="true"><i style="width:${100 * Math.abs(n) / max}%;background:var(${n < 0 ? "--ink" : "--add-mid"})"></i></div></div>`).join("")}</div>`;
    };
    $("#steps").insertAdjacentHTML("beforeend", `<h2>Where the extra homes come from</h2>
      <p>Two views of the same five-year net gain. A project that replaces a planned house only counts the extra homes it delivers.</p>
      <div class="pair">${bars("By type of development", [["Changes to planned projects", middle.channels.planned], ["Additional redevelopment", middle.channels.residential], ["New projects on vacant lots", middle.channels.infill]])}
      ${bars("By building size", Object.entries(middle.sizes).map(([n, total]) => [n === "2" ? "Duplexes" : n + " homes per building", total]))}</div>
      <details class="method"><summary>How we count permits and additional sites</summary>
      <p>We count ${num(middle.gross)} homes permitted in multi-unit projects, subtract ${num(middle.displaced)} planned houses and ${num(middle.removed)} demolitions, leaving ${num(permitted)} net additional permits. Totals use unrounded numbers.</p>
      <p>Chicago lots where zoning allowed multiple homes saw about 60% more redevelopment and 48% more vacant-lot construction than comparable lots limited to one home. We apply the share you selected and scale it by each area’s financial benefit relative to Chicago under the six-home benchmark. Market presets scale the pool of sites with single-family construction.</p></details>`);
  }
  if (s.id === "fees") { const x = Model.feeLoss(s, v, BASE);
    const feeAmount = amount => amount >= 1e9 ? `$${(amount / 1e9).toFixed(1)} billion` : `$${num(amount / 1e6)} million`;
    if (v.funding !== "none") {
      const levy = s.inputs.tax.permits * v.fee * v.cut / 100;
      $("#steps").insertAdjacentHTML("beforeend", `<h3>How the cut is funded</h3><p>At current building levels, the property tax replaces ${feeAmount(levy)} over five years. The net fee loss in the selected market is ${feeAmount(x.total)} after counting fees on extra homes. The levy stays fixed across market presets.</p>`);
    } else $("#steps").insertAdjacentHTML("beforeend", `<h3>What it would cost</h3><p>Local governments would collect about <strong>${feeAmount(x.total)} less</strong> in fees over five years.${x.perHome === null ? " No extra homes are permitted, so a cost per extra home is not defined." : ` That is about $${about(x.perHome)} for each extra home permitted. Most of it goes to homes that would have been built anyway.`}</p>`); }
  if (s.id === "parking") { const x = s.inputs.existingLaw;
    $("#steps").insertAdjacentHTML("beforeend", `<h3>The law already in force</h3><p>We estimate the 2026 state law near transit will itself add about <strong>${about(x.completions)} homes finished by year five</strong> (${about(x.permits)} permitted)${v.start === "nolaw" ? ", which the result above already includes at our central settings." : ". That is separate from the result above, because a new law would not cause it."}</p>`); }
  $('[data-do="reset"]').disabled = !changed(s);
  history.replaceState(null, "", link(s));
  save();
}
const exploreLink = (s, v) => withMarket(`#explore/${s.id}`, Model.controls(s).map(c => `${c.id}=${encodeURIComponent(v[c.id])}`).join("&"));
// A copied URL must reproduce even the default market and default controls
// when the recipient has other settings saved in this browser.
function link(s) {
  const params = new URLSearchParams({ market });
  for (const c of Model.controls(s)) {
    if (settings[s.id][c.id] !== c.value) params.set(c.id, settings[s.id][c.id]);
  }
  return `#explore/${s.id}?${params}`;
}

// How the no-reform number is built, on Compare.
const baselineMethod = () => `<details class="method"><summary>How we get the no-reform number</summary>
    <p>The Census Bureau’s American Community Survey estimates all Illinois homes, including vacant homes. Growth in that total already reflects losses.</p>
    <div class="tblwrap"><table class="tbl sums"><tbody>
      <tr><th scope="row">Homes in 2022</th><td>${num(BASE.acs2022)}</td></tr>
      <tr><th scope="row">Homes in 2025</th><td>${num(BASE.acs2025)}</td></tr>
      <tr><th scope="row">Average gain per year over three years</th><td>${num(BASE.acsPerYear)}</td></tr>
      <tr><th scope="row">Five years at that pace, rounded at the end</th><td>${num(BASE_NOW.finished)}</td></tr>
      ${inMarket() ? `<tr><th scope="row">Change in completions at the ${marketNow().window} building pace</th><td>${num(BASE.completions - BASE_NOW.completions)}</td></tr>
      <tr><th scope="row">Projected net growth in this market</th><td><strong>${num(BASE.finished)}</strong></td></tr>` : ""}
    </tbody></table></div>
    <p>We assume the recent trend continues through 2027–31. Other markets change only projected construction. Each reform counts extra homes finished by 2031 after subtracting any additional homes lost to redevelopment.</p></details>`;
// The full results table, at the end of Compare. Placeholder reforms are left out: their numbers are made up.
const resultsTable = () => `<details class="method"><summary>All results in a table</summary><div class="tblwrap"><table class="tbl"><thead><tr><th scope="col">Reform</th><th scope="col">Homes finished by year five</th><th scope="col">Low</th><th scope="col">High</th><th scope="col">Above no reform</th></tr></thead>
    <tbody><tr><th scope="row">No reform</th><td>${about(BASE.finished)}</td><td>–</td><td>–</td><td>–</td></tr>
    ${ALL.filter(s => s.status === "model").flatMap(s => s.id === "parking" ? [["", { ...settings[s.id], start: "current" }], [" (alternative: no 2026 state law)", { ...settings[s.id], start: "nolaw" }]] .map(([n, v]) => [s, n, v]) : [[s, "", settings[s.id]]]).map(([s, n, v]) => { const e = Model.estimate(s, v, BASE), hypothetical = v.start === "nolaw"; return `<tr><th scope="row">${s.name}${n}${tag(s)}</th><td><strong>${about(e.mid)}</strong></td><td>${about(e.low)}</td><td>${about(e.high)}</td><td>${hypothetical ? "–" : pct(e.pct)}</td></tr>`; }).join("")}</tbody></table></div>
    <p class="soft">Net of homes torn down, over five years${ALL.some(changed) ? ", using your settings" : ""}${inMarket() ? `, in a building market like ${marketNow().window}` : ""}. The parking alternative uses an imagined baseline without the 2026 state law, so its percentage above today’s baseline is not shown. Reforms not modeled yet are left out.</p>
    <button class="download-small" data-do="csv">Download CSV</button></details>`;

// ---- moving between views ----
let view = "", current = ALL.find(s => s.id === "tod");
function route(scroll = true) {
  const [path, query = ""] = location.hash.slice(1).split("?"), [page, id] = path.split("/");
  if (page === "main") return;
  view = ["compare", "explore"].includes(page) ? page : "compare";
  const params = new URLSearchParams(query);
  if (params.has("market")) setMarket(params.get("market"));   // links without one keep the market already chosen
  if (view === "explore") {
    current = ALL.find(s => s.id === id) ?? current;
    // Bare navigation links preserve settings. A market-only link resets the controls.
    if ([...params].length) settings[current.id] = Model.clean(current, Object.fromEntries(params));
  }
  $("#main").innerHTML = view === "compare" ? compare() : explore(current);
  if (view === "explore") { update(current); }
  save();
  $$("nav[aria-label=Pages] a").forEach(a => a.getAttribute("href") === "#" + view ? a.setAttribute("aria-current", "page") : a.removeAttribute("aria-current"));
  $("#tip").hidden = true;
  if (scroll) { scrollTo(0, 0); $("#main").focus({ preventScroll: true }); }
}
function csv() {
  const q = x => `"${String(x).replaceAll('"', '""')}"`;
  const lines = [["reform", "status", "net_homes_finished_by_year_five", "finished_low", "finished_high", "finished_percent_above_no_reform", "settings"],
    ["No reform", "model", Math.round(BASE.finished), "", "", "", `Building market: ${marketNow().label} (${marketNow().window}); 2022–25 ACS housing trend adjusted for the change in completions`],
    ...ALL.filter(s => s.status === "model").flatMap(s => {
      const selected = settings[s.id], variants = s.id === "parking"
        ? [["Remove parking minimums (current law)", { ...selected, start: "current" }], ["Remove parking minimums (alternative: no 2026 state law)", { ...selected, start: "nolaw" }]]
        : [[s.name, selected]];
      return variants.map(([name, v]) => { const e = Model.estimate(s, v, BASE), hypothetical = s.id === "parking" && v.start === "nolaw";
        return [name, s.status, Math.round(e.mid), Math.round(e.low), Math.round(e.high), hypothetical ? "" : (100 * e.pct).toFixed(2),
          [`Building market: ${marketNow().label} (${marketNow().window})`, ...Model.controls(s).map(c => `${c.label}: ${show(c, v[c.id])}`)].join("; ")]; });
    })];
  const a = Object.assign(document.createElement("a"), { href: URL.createObjectURL(new Blob(["﻿" + lines.map(l => l.map(q).join(",")).join("\n")], { type: "text/csv" })), download: "illinois-housing-reforms.csv" });
  a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 1000);
}
$("#main").addEventListener("input", ev => {
  if (ev.target.name === "market") {
    setMarket(ev.target.value); const wasOpen = ev.target.closest("details")?.open;
    history.replaceState(null, "", view === "explore" ? link(current) : withMarket("#" + view));
    route(false); const box = $("details.market"); if (box && wasOpen) box.open = true; $(`input[name=market][value="${market}"]`)?.focus();
    return;
  }
  if (ev.target.id === "adjust-places") { adjustPlaces = ev.target.checked; $("#adu-places").innerHTML = aduPlaces(current, settings[current.id]); return; }
  if (editFeePolicy(ev.target)) return;
  const c = Model.controls(current).find(c => c.id === ev.target.dataset.c); if (!c) return;
  if (ev.target.type === "number" && !ev.target.validity.valid) { ev.target.reportValidity(); return; }
  const value = c.options ? c.options.find(o => o.id === ev.target.value)?.id : Number(ev.target.value);
  if (value === undefined) return;
  settings[current.id][c.id] = value;
  update(current);
});
$("#main").addEventListener("change", ev => {
  if (editFeePolicy(ev.target, true)) return;
  if (ev.target.type !== "number") return;
  const c = Model.controls(current).find(c => c.id === ev.target.dataset.c); if (!c) return;
  if (!ev.target.validity.valid) { ev.target.reportValidity(); return; }
  settings[current.id][c.id] = Number(ev.target.value); update(current);
});
$("#main").addEventListener("click", async ev => {
  const b = ev.target.closest("[data-do]"); if (!b) return;
  if (b.dataset.do === "csv") csv();
  if (b.dataset.do === "reset") { settings[current.id] = Model.defaults(current); history.replaceState(null, "", link(current)); route(false); $("#main").focus({ preventScroll: true }); }
  if (b.dataset.do === "resetall") {
    ALL.forEach(s => settings[s.id] = Model.defaults(s));
    adjustPlaces = false;
    setMarket(APP_DATA.centralMarket);
    history.replaceState(null, "", "#compare");
    route(false);
    $("#main").focus({ preventScroll: true });
  }
  if (b.dataset.do === "share") {
    let msg = "Link copied"; try { await navigator.clipboard.writeText(location.href); } catch { msg = "Copy the address bar instead"; }
    b.textContent = msg; setTimeout(() => b.textContent = "Copy link to these settings", 2000);
  }
});
const tip = $("#tip");
addEventListener("pointermove", ev => {
  const t = ev.target.closest?.("[data-tip]"); tip.hidden = !t; if (!t) return;
  tip.textContent = t.dataset.tip;
  tip.style.left = Math.min(ev.clientX + 14, innerWidth - tip.offsetWidth - 8) + "px"; tip.style.top = Math.max(8, ev.clientY - tip.offsetHeight - 12) + "px";
});
let wide = innerWidth;
addEventListener("resize", () => { if (innerWidth === wide) return; wide = innerWidth; view === "explore" ? update(current) : route(false); });
addEventListener("hashchange", () => route());
restore();
route(false);
