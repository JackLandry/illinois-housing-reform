// The arithmetic behind the page. No layout here, so it can be tested alone (tests/model.test.js).
const Model = (() => {
  // Straight-line reading between tested points. points: [[setting, value, value2], ...]; col picks the value.
  function interpolate(points, x, col = 1) {
    if (x <= points[0][0]) return points[0][col];
    for (let i = 1; i < points.length; i++) {
      const [a, b] = [points[i - 1], points[i]];
      if (x <= b[0]) return a[col] + (b[col] - a[col]) * (x - a[0]) / (b[0] - a[0]);
    }
    return points[points.length - 1][col];
  }

  // Interpolate fixed-price responses, then clear the statewide market once.
  function parkingByType(s, v) {
    const i = s.inputs, parts = [i.outside[v.minimum][v.curve]];
    if (v.start === "nolaw") parts.push(i.near.half[v.minimum][v.curve]);
    const types = ["small", "large"];
    const rows = Object.fromEntries(types.map(type => {
      const coefficient = j => parts.reduce((n, p) => n + interpolate(
        i.values.map((x, k) => [100 * x, p[type].response[v.response][k][j]]), v.worth), 0);
      const cost = coefficient(0), slope = coefficient(1), curvature = coefficient(2);
      const room = parts.reduce((n, p) => n + p[type].room, 0) * v.limited / 100, demo = cost * i.demolition[type];
      return [type, { cost, slope, curvature, room, demo, net: cost + room - demo }];
    }));
    // Match parking_feedback in parking_lib.R. Solve in finished homes
    // to retain precision even for very small price changes. With the response ramp (since 2026-12-17) the two channels
    // finish different shares of their full-pace permits by year five: cheaper building follows the fee cut's ramp, room
    // on the lot the transit ramp (i.timing, from app/export_app_data.R).
    const fc = t => i.timing.cost[t].finished, fd = t => i.timing.density[t].finished;
    const fixed = types.reduce((n, t) => n + (rows[t].cost - rows[t].demo) * fc(t) + rows[t].room * fd(t), 0);
    // Second-order expansion around unchanged prices, summed across regional elasticities.
    const loss = (t, homes) => {
      const drop = -Math.expm1(-Math.log1p(homes / i.stock) / i.demand);
      return drop * (rows[t].slope - drop * rows[t].curvature);
    };
    let low = 0, high = fixed;
    for (let k = 0; k < 45; k++) {
      const mid = (low + high) / 2;
      if (mid + types.reduce((n, t) => n + loss(t, mid) * (1 - i.demolition[t]) * fc(t), 0) > fixed) high = mid;
      else low = mid;
    }
    // Then the ramp: each channel keeps its share of the full-pace permits (ramp_parking in parking_lib.R).
    for (const t of types) {
      const r = rows[t], pc = i.timing.cost[t].permits, pd = i.timing.density[t].permits;
      r.lost = loss(t, high);
      r.demo = (r.cost - r.lost) * i.demolition[t];
      r.finished = (r.cost - r.lost - r.demo) * fc(t) + r.room * fd(t);
      r.costNet = (r.cost - r.lost - r.demo) * pc;
      r.fullPace = r.cost + r.room - r.lost - r.demo;
      [r.cost, r.lost, r.demo, r.room] = [r.cost * pc, r.lost * pc, r.demo * pc, r.room * pd];
      r.net = r.cost + r.room - r.lost - r.demo;
    }
    return rows;
  }
  // Gross permits, homes demolished for them and the difference, for single-family homes and for larger buildings.
  // Read between R runs at $500 saving intervals, never scale the benchmark response proportionally.
  // Each run already includes the response ramp chosen (v.pace), which also changes the price feedback.
  const feePace = (s, v) => v.pace ?? s.inputs.timing.central;
  // Match prototypes/fees_il/tax_swap.R. Clear demand at the service price
  // before deducting the present value of permanent property tax payments.
  function fundedFees(tax, timing, v, saving) {
    const rows = tax.rows.map(r => {
      const levy = saving * r.countyLevy;
      const demo = v.demo === "none" ? 0 : v.demo === "double" ? 2 * r.main : r[v.demo];
      const margin = saving / r.value - levy / tax.yield[r.type];
      const elasticity = tax.elasticity[v.model][r.region];
      const gross = p => r.base * timing[r.type].permits * ((p + margin) ** elasticity - 1);
      return { type: r.type, gross, demo, done: (1 - demo) * timing[r.type].finished / timing[r.type].permits };
    });
    let lo = .8, hi = 1.2;
    for (let i = 0; i < 40; i++) {
      const p = (lo + hi) / 2;
      const added = rows.reduce((n, r) => n + r.gross(p) * r.done, 0);
      if (added > tax.stock * (p ** -tax.demand - 1)) hi = p;
      else lo = p;
    }
    const totals = { single: { gross: 0, demo: 0 }, multi: { gross: 0, demo: 0 } };
    for (const r of rows) {
      const t = totals[r.type], gross = r.gross((lo + hi) / 2);
      t.gross += gross;
      t.demo += gross * r.demo;
      t.net = t.gross - t.demo;
    }
    return totals;
  }
  function feesByType(s, v) {
    const saving = (v.fee ?? s.inputs.fee) * v.cut / 100, pace = feePace(s, v), grid = s.inputs.feeGrid;
    if (saving && v.funding === "county")
      return fundedFees(s.inputs.tax, s.inputs.timing.cases[pace], v, saving);
    const benchmark = s.inputs.runs[pace][v.model][v.demo];
    return Object.fromEntries(["single", "multi"].map(type => {
      const at = key => saving === s.inputs.fee * s.inputs.cut ? benchmark[type][key]
        : interpolate(grid.savings.map(amount => [amount, grid.runs[amount][pace][v.model][v.demo][type][key]]), saving);
      const gross = at("gross"), demo = at("demo");
      return [type, { gross, demo, net: gross - demo }];
    }));
  }

  // ---- building market ----
  // A market preset multiplies single-family building by m_sf and building with 2+ homes by m_mf, in the baseline and in
  // every reform (prototypes/market_environment/). base.market holds them; without it the current market is used.
  const CURRENT = { single: 1, multi: 1 };
  const mk = base => base?.market ?? CURRENT;
  // Net permits by the market's two types, before the market is applied.
  const permitsByMarketType = {
    adu: (s, v) => ({ single: aduTotal(s, v) }),
    tod: (s, v) => ({ multi: todNet(s, v) * todRamp(s, v).permits }),
    parking(s, v) { const t = parkingByType(s, v); return { multi: t.small.net + t.large.net }; },
    fees(s, v) { const t = feesByType(s, v); return { single: t.single.net, multi: t.multi.net }; },
    middle: () => ({ single: 1 })
  };
  // The factor the market applies to a reform's net permits: a blend by type where a reform has both.
  function permitFactor(s, v, base) {
    const m = mk(base), parts = Object.entries(permitsByMarketType[s.id](s, v)), total = parts.reduce((n, [, x]) => n + x, 0);
    return total > 0 ? parts.reduce((n, [type, x]) => n + x * m[type], 0) / total : 1;
  }

  // ---- transit timing ----
  // Net permits at the full yearly pace from year one, from the block model.
  const todNet = (s, v) => s.inputs.scenarios[v.hubs][v.commute].cases[v.density].net[v.demo ?? "fixed_mix"][v.effect][v.carry];
  // A ramp gives year t a share of the full pace; each year's permits finish after the Census build time for 2+ unit
  // buildings (prototypes/tod_il/project_blocks_il.R). permits and finished are shares of the five-year full-pace total.
  function todRamp(s, v) {
    const r = s.inputs.ramp.cases[v.pace ?? s.inputs.ramp.central], sum = a => a.reduce((x, y) => x + y, 0);
    return { pace: r.pace, finishedByYear: r.finished, permits: sum(r.pace) / 5, finished: sum(r.finished) / 5 };
  }

  // ADU paths at the reader's share of homes where ADUs are already legal. The deduction for those homes grows in
  // proportion to the share, and every year's permits and completions shrink or grow with what is left.
  // The response speed (v.pace) gives the share of the full yearly pace reached each year. Each year's permits are then
  // finished on the four-city closeout schedule, as in statewide_scenarios.R.
  function aduPaths(s, v) {
    const i = s.inputs, run = i.scenarios[v.uptake];
    const gross = run.gross, listed = gross - run.mature;
    const deduction = listed * v.legal / i.legalShare, mature = gross - deduction;
    const permits = i.ramp.cases[v.pace ?? i.ramp.central].map(w => mature * w);
    return { per10000: gross * 1e4 / i.homes, gross, deduction, mature, share: (v.added ?? 100) / 100,
      permits, completions: permits.map((_, year) => i.completionSharesByLag.reduce((n, w, lag) => n + w * (permits[year - lag] ?? 0), 0)) };
  }

  const aduTotal = (s, v) => { const run = aduPaths(s, v); return run.permits.slice(0, 5).reduce((a, b) => a + b, 0) * run.share; };
  // Net homes finished by the end of year five: the headline outcome. Net permits are the leading indicator.
  // base carries the building market; each type is scaled by its own multiplier.
  const finishedBy = {
    adu(s, v, m) { const run = aduPaths(s, v); return run.completions.slice(0, 5).reduce((a, b) => a + b, 0) * run.share * m.single; },
    tod: (s, v, m) => todNet(s, v) * todRamp(s, v).finished * m.multi,
    parking(s, v, m) { const t = parkingByType(s, v); return (t.small.finished + t.large.finished) * m.multi; },
    fees(s, v, m) {
      // A ramped permit is finished by year five with probability finished / permits (prototypes/completion_timing/timing_lib.R).
      const t = feesByType(s, v), c = s.inputs.timing.cases[feePace(s, v)], done = k => c[k].finished / c[k].permits;
      return t.single.net * done("single") * m.single + t.multi.net * done("multi") * m.multi; },
    middle: (s, v, m) => middleRun(s, v, { market: m }).net
  };
  const finished = (s, v, base) => finishedBy[s.id]?.(s, v, mk(base)) ?? null;

  // Net permits and net homes finished in each of the five years.
  // ADUs follow each year's permits through the closeout schedule. Transit, parking and fees follow their response ramps:
  // year t gets its share of the full yearly pace, and those permits finish after Census Midwest build times by type
  // (byYear, from app/export_app_data.R). Missing middle tracks removals at permitting. Each table is
  // scaled to the scenario's own five-year total, so it always adds up to the headline.
  // Each part: net permits over five years, and the ramp it follows ({ permits, byYear }).
  const rampedParts = {
    parking(s, v) {
      const t = parkingByType(s, v), r = s.inputs.timing;
      return ["small", "large"].flatMap(k => [[t[k].costNet, r.cost[k]], [t[k].room, r.density[k]]]);
    },
    fees(s, v) { const t = feesByType(s, v), c = s.inputs.timing.cases[feePace(s, v)]; return [[t.single.net, c.single], [t.multi.net, c.multi]]; }
  };
  // R selects project sizes for each legal cap and premium. The number of sites
  // follows the single-family market. Uptake affects switches only, and rises over the five years.
  function middleRun(s, v, base) {
    const grid = s.inputs.grid[v.price][Math.round(v.premium)][v.size], t = s.inputs.timing[v.pace];
    const sum = xs => xs.reduce((a, b) => a + b, 0);
    const annual = t.permits.map(() => 0), permits = [...annual], channels = {}, sizes = {};
    let gross = 0, displaced = 0, removed = 0, completed = 0, forgone = 0;
    for (const [site, counts] of Object.entries(grid)) {
      const factor = mk(base).single * v.eligible / 75;
      // Each permit year's strength relative to the exported 50% case. Switching rises from the chosen year-one share.
      const strength = year => (site === "planned" ? Math.min(100, v.uptake * s.inputs.switching[year]) : v.activity) / 50;
      channels[site] = 0;
      counts.forEach((count, j) => {
        const size = j + 2;
        if (size > Number(v.size)) return;
        sizes[size] ??= 0;
        const n = factor * count;
        t.permits.forEach((share, year) => {
          const pace = share * strength(year), finish = type => sum(t[type].map((row, permitYear) => row[year] * strength(permitYear)));
          const added = n * size * pace, built = n * size * finish("multi");
          const lost = site === "residential" ? n * pace : 0;
          const skipped = site === "planned" ? n * pace : 0;
          const unbuilt = site === "planned" ? n * finish("house") : 0;
          gross += added; displaced += skipped; removed += lost; completed += built; forgone += unbuilt;
          permits[year] += added - skipped - lost;
          const net = built - unbuilt - lost;
          annual[year] += net; channels[site] += net; sizes[size] += net;
        });
      });
    }
    return { permits, finished: annual, net: sum(annual), gross, displaced, removed, completed, forgone, channels, sizes };
  }
  // The market scales every year by the same factors as the five-year totals, because each preset describes a market
  // already in place before year one.
  function yearly(s, v, timing, base) {
    if (s.id === "middle") {
      const { permits, finished } = middleRun(s, v, base);
      return { permits, finished };
    }
    const k = permitFactor(s, v, base), now = finished(s, v), f = now > 0 ? finished(s, v, base) / now : 1;
    const y = yearlyNow(s, v, timing);
    return { permits: y.permits.map(n => n * k), finished: y.finished.map(n => n * f) };
  }
  function yearlyNow(s, v, timing) {
    if (s.id === "adu") { const run = aduPaths(s, v); return { permits: run.permits.slice(0, 5).map(n => n * run.share), finished: run.completions.slice(0, 5).map(n => n * run.share) }; }
    if (s.id === "tod") { const r = todRamp(s, v), annual = todNet(s, v) / 5; return { permits: r.pace.map(w => annual * w), finished: r.finishedByYear.map(x => annual * x) }; }
    if (rampedParts[s.id]) {
      // Five-year net n under a ramp issuing a share p of full-pace permits means a full yearly pace of n / (5 p).
      const parts = rampedParts[s.id](s, v), add = key => [0, 1, 2, 3, 4].map(j => parts.reduce((n, [net, r]) => n + (r.permits > 0 ? net / (5 * r.permits) : 0) * r.byYear[key][j], 0));
      // These add up to the five-year totals by construction; the tests check it.
      return { permits: add("permits"), finished: add("finished") };
    }
    throw new Error("Unknown scenario " + s.id);
  }
  // What a fee cut costs local governments: the cut on homes built anyway, less reduced fees on the extra homes.
  function feeLoss(s, v, base) {
    const t = feesByType(s, v), m = mk(base), cut = v.cut / 100;
    const total = (v.fee ?? s.inputs.fee) * (base.permits * cut - (t.single.gross * m.single + t.multi.gross * m.multi) * (1 - cut));
    const net = result(s, v, base);
    return { total, perHome: net > 0 ? total / net : null };
  }

  // One formula per scenario. Each returns the steps shown to the reader; the last step's value is the result.
  // kind: "count" | "percent" | "factor" | "money"
  const formulas = {
    adu(s, v) {
      const i = s.inputs, run = aduPaths(s, v);
      const total = run.permits.slice(0, 5).reduce((a, b) => a + b, 0);
      return [
        { text: "Single-family homes in Illinois", value: i.homes, kind: "count", context: true },
        { text: `Annual uptake (${run.per10000.toFixed(3)} per 10,000)`, value: run.gross / i.homes, kind: "percent", context: true },
        { text: "Annual ADU permits at that rate", value: run.gross, kind: "count" },
        { text: "Annual permits deducted because some ADU development is already legal", value: run.deduction, kind: "count", op: "−" },
        { text: "Years", value: 5, kind: "factor", op: "×" },
        { text: "Ramp-up: permits not yet reached while adoption builds to its full pace", value: Math.max(0, 5 * run.mature - total), kind: "count", op: "−" },
        { text: "Existing homes demolished (ADUs add onto existing lots)", value: 0, kind: "count", op: "−" },
        { text: "ADUs that add no home: offices, guest rooms, short-term rentals or units made legal", value: total * (1 - run.share), kind: "count", op: "−" },
        { text: "Net extra homes permitted over five years", value: total * run.share, kind: "count", op: "=" }];
    },
    tod(s, v) {
      const area = s.inputs.scenarios[v.hubs][v.commute];
      const c = area.cases[v.density], gross = c.gross[v.effect][v.carry], net = todNet(s, v), demo = gross - net, r = todRamp(s, v);
      return [
        { text: "Extra homes built over five years if builders responded fully from day one", value: gross, kind: "count" },
        demo >= 0 ? { text: "More existing homes demolished than without the reform", value: demo, kind: "count", op: "−" }
          : { text: "Fewer existing homes demolished than without the reform", value: -demo, kind: "count", op: "+" },
        { text: "Share of that pace reached over five years, as builders take time to respond", value: r.permits, kind: "percent", op: "×" },
        { text: "Net extra homes permitted over five years", value: net * r.permits, kind: "count", op: "=" }];
    },
    parking(s, v) {
      const t = parkingByType(s, v), sum = k => t.small[k] + t.large[k], i = s.inputs;
      return [
        { text: "Homes in buildings with 2 or more units expected where the rules would end", value: i.homes.outside + (v.start === "nolaw" ? i.homes.near : 0), kind: "count", context: true },
        { text: "Extra homes because building costs less", value: sum("cost"), kind: "count" },
        { text: "Extra homes because less of the lot is used for parking", value: sum("room"), kind: "count", op: "+" },
        { text: "Fewer apartments permitted as new supply lowers rents", value: sum("lost"), kind: "count", op: "−" },
        { text: "Existing homes demolished to make room", value: sum("demo"), kind: "count", op: "−" },
        { text: "Net extra homes permitted over five years", value: sum("net"), kind: "count", op: "=" }];
    },
    fees(s, v, base) {
      const t = feesByType(s, v), gross = t.single.gross + t.multi.gross, demo = t.single.demo + t.multi.demo;
      return [
        { text: "Fees saved on each home", value: (v.fee ?? s.inputs.fee) * v.cut / 100, kind: "money", context: true },
        { text: "Homes permitted over five years with no reform", value: base.permits, kind: "count", context: true },
        { text: "Share of the full pace reached over five years, as builders take time to respond (included below)", value: s.inputs.timing.cases[feePace(s, v)].single.permits, kind: "percent", context: true },
        { text: "Extra single-family homes", value: t.single.gross, kind: "count" },
        { text: "Extra homes in buildings with 2 or more units", value: t.multi.gross, kind: "count", op: "+" },
        { text: "Existing homes demolished to make room", value: demo, kind: "count", op: "−" },
        { text: "Net extra homes permitted over five years", value: gross - demo, kind: "count", op: "=" }];
    },
    middle(s, v) {
      const r = middleRun(s, v);
      return [
        { text: "Homes permitted in new multi-unit projects", value: r.gross, kind: "count" },
        { text: "Planned houses replaced by those projects", value: r.displaced, kind: "count", op: "−" },
        { text: "Existing homes removed on new redevelopment sites", value: r.removed, kind: "count", op: "−" },
        { text: "Net extra homes permitted over five years", value: r.gross - r.displaced - r.removed, kind: "count", op: "=" }];
    }
  };

  const controls = s => [...s.law, ...s.assumptions];
  const defaults = s => Object.fromEntries(controls(s).map(c => [c.id, c.value]));
  // The market, when it is not today's, adds one step before the result.
  function steps(s, v, base) {
    const st = formulas[s.id](s, v, base), m = mk(base);
    if (m === CURRENT || (m.single === 1 && m.multi === 1)) return st;
    const k = permitFactor(s, v, base), last = st.at(-1), what = { middle: "single-family", adu: "single-family", tod: "apartment", parking: "apartment", fees: "single-family and apartment" }[s.id];
    return [...st.slice(0, -1), { text: `In a building market like ${m.window}: ${what} building at this share of today’s pace`, value: k, kind: "percent", op: "×" },
      { ...last, value: last.value * k }];
  }
  const result = (s, v, base) => steps(s, v, base).at(-1).value;

  // The two outcomes. "finished" (net homes finished by year five) is the headline; "permits" is net permits.
  const measure = (m, base) => m === "permits"
    ? { value: (s, v) => result(s, v, base), base: null }
    : { value: (s, v) => finished(s, v, base), base: base.finished };

  // Parking exposes its policy baseline in both the headline and the assumption controls.
  const assumptionControls = s => s.id === "parking" ? controls(s) : s.assumptions;

  // Move one assumption at a time across its tested values, holding the rest.
  function drivers(s, v, base, m = "finished") {
    const f = measure(m, base).value;
    return assumptionControls(s).map(c => {
      const settings = c.options ? c.options.map(o => o.id) : [c.min, c.max];
      const tries = settings.map(x => ({ setting: x, value: f(s, { ...v, [c.id]: x }) })).sort((a, b) => a.value - b.value);
      return { control: c, low: tries[0], high: tries.at(-1) };
    });
  }

  // The range shown everywhere, by the same rule as the model documents (docs/MODEL_AND_ASSUMPTIONS.md, section 3): move the
  // main assumption behind a reform, or two together for transit and parking, to its tested ends (s.range.ends in data.js).
  // Every other setting, including how fast builders respond, stays where the reader has it. Not a confidence interval.
  // Only finished homes have a stock-growth denominator.
  const rangeFor = (s, v) => s.duplexRange && v.size === "2" ? s.duplexRange : s.range;
  function estimate(s, v, base, m = "finished") {
    const { value, base: b } = measure(m, base), mid = value(s, v), ends = rangeFor(s, v).ends.map(o => value(s, { ...v, ...o }));
    return { mid, low: Math.min(mid, ...ends), high: Math.max(mid, ...ends), pct: b === null ? null : mid / b };
  }

  // Keep only known settings from a shared link; clamp numbers to the tested range.
  function clean(s, raw) {
    return Object.fromEntries(controls(s).map(c => {
      const x = raw[c.id];
      if (c.options) return [c.id, c.options.find(o => o.id === x)?.id ?? c.value];
      const n = Number(x);
      if (x == null || String(x).trim() === "" || !Number.isFinite(n)) return [c.id, c.value];
      // Shared links must select a value the control can actually display.
      const bounded = Math.min(c.max, Math.max(c.min, n));
      return [c.id, c.min + c.step * Math.round((bounded - c.min) / c.step)];
    }));
  }

  // Two significant figures (the nearest 100 from 10,000 to 20,000, as the documents round), so the display never claims more precision than the models have.
  function roundish(x) {
    if (x < 1) return 0;
    const p = 10 ** Math.max(0, Math.floor(Math.log10(x)) - 1);
    const step = x >= 1e4 && x < 2e4 ? 100 : p;
    return Math.round(x / step) * step;
  }
  // Same logistic fit as parking_lib.R, using parking_il/output/cut_curves.csv.
  const parkingFits = {
    central: [0.3483298479392246, 0.2, 19.15103487449868],
    sharp: [0.3047158546852763, 0.5, 16.82340038857582],
    gentle: [0.4002924675055422, 0.1, 22.832521496280684]
  };
  function parkingCut(curve, drivingPercent) {
    const [max, slope, midpoint] = parkingFits[curve];
    return max / (1 + Math.exp(-slope * (100 - drivingPercent - midpoint)));
  }
  return { middleRun, rangeFor, parkingCut, interpolate, controls, assumptionControls, defaults, steps, result, finished, yearly, aduPaths, feeLoss, permitFactor, drivers, estimate, clean, roundish };
})();
if (typeof module !== "undefined") module.exports = Model;
