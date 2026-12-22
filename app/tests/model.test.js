// Run: node --test app/tests/*.test.js
const test = require("node:test"), assert = require("node:assert");
const D = require("../data.js"), M = require("../model.js");
const S = id => D.scenarios.find(s => s.id === id), B = D.baseline;
const at = (id, o = {}) => M.result(S(id), { ...M.defaults(S(id)), ...o }, B);
const lawOptions = s => s.law[0].options ?? [s.law[0].min, s.law[0].value, s.law[0].max].map(id => ({ id }));
// The baseline under a market preset, built the way app.js builds it.
const market = id => { const p = D.markets.find(m => m.id === id), b = p.baseline;
  return { ...B, permits: b.gross_permits, completions: b.completions, finished: b.net_finished, market: p }; };
const near = (a, b, tol = 1) => assert.ok(Math.abs(a - b) <= tol, `${a} is not within ${tol} of ${b}`);

test("headline results match the committed model reports", () => {
  // Transit at the central (upzonings) timing. prototypes/tod_il/output/block_projection_il.csv.
  near(at("tod"), 7124); near(M.finished(S("tod"), M.defaults(S("tod")), B), 3432); near(at("tod", { pace: "immediate" }), 13094);
  near(at("tod", { density: "mid" }), 3001);
  // Parking: prototypes/parking_il/output/removed_minimums_sensitivity.csv (both channels ramped).
  near(at("parking"), 49.376, 0.01); near(M.finished(S("parking"), M.defaults(S("parking")), B), 31.489, 0.01);
  // Fees: prototypes/fees_il/output/summary.md and timing_cases.csv.
  near(at("fees"), 10639); near(M.finished(S("fees"), M.defaults(S("fees")), B), 7558); near(at("fees", { model: "quadratic" }), 9274);
  near(at("fees", { model: "land" }), 6743); near(at("fees", { pace: "immediate" }), 12117); near(M.finished(S("fees"), { ...M.defaults(S("fees")), pace: "immediate" }, B), 9000);
  near(M.finished(S("fees"), { ...M.defaults(S("fees")), pace: "caldera_johansson" }, B), 3922);
});
// Model-output comparisons are opt-in: local outputs can be newer than the committed app snapshot.
const fs = require("node:fs"), path = require("node:path");
const table = file => {
  const [head, ...rows] = fs.readFileSync(path.join(__dirname, "../../prototypes", file), "utf8").trim().split("\n")
    .map(l => l.match(/("([^"]*)"|[^,]*)(,|$)/g).map(x => x.replace(/,$/, "").replace(/^"|"$/g, "")));
  return rows.map(r => Object.fromEntries(head.map((h, i) => [h, r[i]])));
};
const integration = process.env.CHECK_MODEL_OUTPUTS === "1";
const modelOutputSkip = integration ? false : "set CHECK_MODEL_OUTPUTS=1 to compare the app with local model outputs";
const RANGE = "tod_il/output/block_projection_range.csv";
const TOD = "tod_il/output/block_projection_demolition_sensitivity.csv", FEES = "fees_il/output/sensitivity.csv";
const PARKING = ["parking_il/output/sensitivity.csv", "parking_il/output/no_state_law_sensitivity.csv"];
const starts = (rows, key, text) => { const r = rows.filter(x => x[key].startsWith(text)); assert.equal(r.length, 1, text); return r[0]; };

test("transit matches the block model at both densities, every demolition case and every tested size and carryover", { skip: modelOutputSkip }, () => {
  const density = { "1,000-1,350": "mid", "400-700": "high" };
  for (const r of table(TOD).filter(r => density[r.target]))
    for (const [effect, col] of [["low", "net_lo"], ["central", "net_permits"]])
      near(at("tod", { density: density[r.target], demo: r.case, effect, pace: "immediate" }), +r[col], 0.01);
  const set = { low: ["low", "half"], outside_low: ["central", "half"], chicago_low: ["low", "same"], central: ["central", "same"], outside_high: ["central", "more"], chicago_high: ["high", "same"], high: ["high", "more"] };
  for (const r of table(RANGE).filter(r => density[r.target])) {
    const [effect, carry] = set[r.case], v = { ...M.defaults(S("tod")), density: density[r.target], effect, carry };
    near(M.result(S("tod"), v, B), +r.permits, 0.01); near(M.finished(S("tod"), v, B), +r.finished, 0.1);
  }
  for (const r of table("tod_il/output/block_projection_il.csv").filter(r => r.area === "Illinois" && density[r.target])) {
    const v = { ...M.defaults(S("tod")), density: density[r.target] };
    near(M.result(S("tod"), v, B), +r.net_permits_ramp, 0.01); near(M.finished(S("tod"), v, B), +r.net_completions_ramp, 0.1);   // ramp shares are exported to 4 decimals
  }
});
test("every market preset matches the market-environment results", { skip: modelOutputSkip }, () => {
  const names = { "Severe downturn": "severe", Weak: "weak", Current: "current", "Multifamily boom": "boom" };
  const ids = { ADUs: "adu", "Transit-oriented density (4-5 stories)": "tod", "Parking reduction": "parking", "Development fees ($25,000 cut)": "fees", "Missing Middle (up to six homes)": "middle" };
  for (const r of table("market_environment/output/market_presets.csv")) {
    const b = market(names[r.preset]);
    if (r.scenario === "Baseline") { near(b.finished, +r.net_finished, 0.01); near(b.finished, B.finished + b.completions - B.completions, .01); continue; }
    const s = S(ids[r.scenario]), d = M.defaults(s);
    near(M.result(s, d, b), +r.net_permits, 0.01); near(M.finished(s, d, b), +r.net_finished, 0.1);
  }
});
test("parking matches the R sensitivity tables from both starting points", { skip: modelOutputSkip }, () => {
  const [parkingNow, parkingNoLaw] = PARKING.map(table);
  const cases = [["Central", {}], ["Sharper curve", { curve: "sharp" }], ["Gentler curve", { curve: "gentle" }],
    ["1.0 spaces per renter", { minimum: "low" }], ["1.5 spaces per renter", { minimum: "high" }], ["Dropped spaces were worth a quarter", { worth: 25 }],
    ["Dropped spaces were worth three quarters", { worth: 75 }], ["Weak regional", { response: "weak" }], ["Strong regional", { response: "strong" }], ["Quadratic regional", { response: "quadratic" }],
    ["Parking never", { limited: 0 }], ["Parking always", { limited: 100 }],
    ["Range low: ", { curve: "sharp", response: "weak" }], ["Range high: ", { curve: "gentle", response: "strong" }],
    ["Low: ", { curve: "sharp", response: "weak", limited: 0 }], ["High: ", { curve: "gentle", response: "strong", limited: 100 }]];
  for (const [name, o] of cases) {
    near(at("parking", o), +starts(parkingNow, "test", name).permits_5yr, 0.1);
    const r = starts(parkingNoLaw, "test", name);
    near(at("parking", { start: "nolaw", ...o }), +r.permits_5yr, 0.3);
    near(M.finished(S("parking"), { ...M.defaults(S("parking")), start: "nolaw", ...o }), +r.completions_5yr, 0.3);
  }
  assert.equal(S("parking").assumptions.some(c => c.id === "chicago"), false);
  near(at("parking", { start: "nolaw", chicago: "one" }), at("parking", { start: "nolaw" }), 0);
  near(at("parking", { chicago: "one" }), at("parking"), 1e-9);
});
test("fees match the R sensitivity table, including the revenue lost", { skip: modelOutputSkip }, () => {
  const fees = table(FEES);
  const cases = [["Main estimate", {}], ["Full saving everywhere", { model: "full" }], ["Quadratic Census permits", { model: "quadratic" }], ["Former land-price model", { model: "land" }],
    ["Weak response", { model: "weak" }], ["Strong response", { model: "strong" }], ["No demolitions", { demo: "none" }], ["Chicago teardown rate", { demo: "chicago" }], ["Twice the estimated", { demo: "double" }]];
  for (const [name, o] of cases) {
    const r = fees.find(row => row.scenario === name) ?? starts(fees, "scenario", name), x = M.feeLoss(S("fees"), { ...M.defaults(S("fees")), ...o }, B);
    near(at("fees", o), +r.net, 0.1); near(x.total / +r.loss, 1, 1e-4); near(x.perHome / +r.per_net, 1, 1e-3);
  }
});
test("custom fees match direct R runs, including completions and fee receipts", () => {
  const s = S("fees"), v = { ...M.defaults(s), fee: 20000 };
  // Direct run(starting_fee = 20000), not 40% of the challenge's response.
  near(M.result(s, v, B), 4107.064188, 0.01);
  near(M.finished(s, v, B), 2919.873057, 0.01);
  near(M.feeLoss(s, v, B).total, 914447158, 1);
  assert.ok(Math.abs(M.result(s, v, B) - at("fees") * .4) > 100);
  assert.equal(M.steps(s, v, B)[0].value, 10000);
  // Between grid points: direct R result is 4212.246 permits, 2994.612 finished.
  near(at("fees", { fee: 20500 }), 4212.246, 0.1);
  near(M.finished(s, { ...v, fee: 20500 }, B), 2994.612, 0.1);
});
test("custom fees retain the benchmark and work with every response and demolition case", () => {
  const s = S("fees"), d = M.defaults(s), sum = a => a.reduce((x, y) => x + y, 0);
  for (const pace of Object.keys(s.inputs.runs)) for (const model of Object.keys(s.inputs.runs[pace]))
    for (const demo of Object.keys(s.inputs.runs[pace][model])) {
      const run = s.inputs.runs[pace][model][demo], grid = s.inputs.feeGrid.runs[25000][pace][model][demo];
      for (const type of ["single", "multi"]) for (const key of ["gross", "demo"])
        near(grid[type][key], run[type][key], 1e-5);
      let prior = 0;
      for (const fee of [0, 10000, 20000, 50000]) {
        const v = { ...d, fee, pace, model, demo }, net = M.result(s, v, B), y = M.yearly(s, v, D.timing, B);
        assert.ok(net >= prior); prior = net;
        near(sum(y.permits), net, 1e-6);
        near(sum(y.finished), M.finished(s, v, B), 1e-6);
        const e = M.estimate(s, v, B);
        assert.ok(e.low <= e.mid && e.mid <= e.high);
      }
    }
  const zero = { ...d, fee: 0 };
  assert.equal(M.finished(s, zero, B), 0);
  assert.deepEqual(M.feeLoss(s, zero, B), { total: 0, perHome: null });
  assert.equal(M.clean(s, { fee: "20000" }).fee, 20000);
  assert.equal(M.clean(s, { fee: "-1" }).fee, 0);
  assert.equal(M.clean(s, { fee: "90000" }).fee, 50000);
  assert.equal(M.clean(s, { fee: "<script>" }).fee, 50000);
});
test("custom fee revenue and yearly totals use the selected building market", () => {
  const s = S("fees"), v = { ...M.defaults(s), fee: 20000 }, b = market("weak"), y = M.yearly(s, v, D.timing, b);
  const run = s.inputs.feeGrid.runs[10000][v.pace][v.model][v.demo];
  const expected = 10000 * (b.permits - run.single.gross * b.market.single - run.multi.gross * b.market.multi);
  near(M.feeLoss(s, v, b).total, expected, 1e-6);
  near(y.permits.reduce((x, z) => x + z, 0), M.result(s, v, b), 1e-6);
  near(y.finished.reduce((x, z) => x + z, 0), M.finished(s, v, b), 1e-6);
});
test("percentage fee cuts match R, from no reform to removing the entire fee", () => {
  const s = S("fees"), d = M.defaults(s);
  assert.equal(d.fee, 50000); assert.equal(d.cut, 50);
  for (const [cut, net, finished, loss] of [
    [0, 0, 0, 0], [25, 5164.435, 3671.122, 987052745],
    [75, 16431.484, 11665.229, 3373059847], [100, 22551.454, 15999.865, 4797350000]
  ]) {
    const v = { ...d, cut }, y = M.yearly(s, v, D.timing, B);
    near(M.result(s, v, B), net, .01);
    near(M.finished(s, v, B), finished, .01);
    near(M.feeLoss(s, v, B).total, loss, 1);
    near(y.finished.reduce((x, z) => x + z, 0), M.finished(s, v, B), 1e-6);
  }
  assert.equal(M.feeLoss(s, { ...d, cut: 0 }, B).perHome, null);
  // Same dollar saving gives the same production, but not the same fee receipts.
  const all = { ...d, fee: 25000, cut: 100 };
  near(M.result(s, all, B), M.result(s, d, B), 1e-6);
  near(M.finished(s, all, B), M.finished(s, d, B), 1e-6);
  assert.notEqual(M.feeLoss(s, all, B).total, M.feeLoss(s, d, B).total);
  assert.equal(M.clean(s, { cut: "75" }).cut, 75);
  assert.equal(M.clean(s, { cut: "-1" }).cut, 0);
  assert.equal(M.clean(s, { cut: "101" }).cut, 100);
  assert.equal(M.clean(s, { cut: "invalid" }).cut, 50);
});
test("retired fee response options are not selectable or restored from old links", () => {
  const s = S("fees");
  assert.deepEqual(s.assumptions.find(c => c.id === "model").options.map(o => o.id),
    ["weak", "quadratic", "linear", "strong"]);
  for (const model of ["land", "full"]) assert.equal(M.clean(s, { model }).model, "linear");
});
test("missing middle reselects projects and deducts displaced homes and removals once", () => {
  const s = S("middle"), d = M.defaults(s);
  for (const [size, permits, net, low, high] of [["2",3078,644,394,940], ["4",9746,3504,378,12234], ["6",14266,5483,906,15051]]) {
    const v = { ...d, size }, r = M.middleRun(s,v), e = M.estimate(s,v,B);
    near(at("middle",v),permits,.51);
    near(e.mid,net,.51); near(e.low,low,.51); near(e.high,high,.51);
    near(r.net,r.completed-r.forgone-r.removed,1e-7);
    near(r.net,Object.values(r.sizes).reduce((a,b)=>a+b),1e-7);
    near(r.net,Object.values(r.channels).reduce((a,b)=>a+b),1e-7);
    assert.equal(Object.keys(r.sizes).length,+size-1);
    near(M.finished(s,{...v,activity:0}),r.channels.planned,1e-7);
    near(M.finished(s,{...v,uptake:0}),r.channels.infill+r.channels.residential,1e-7);
    near(at("middle",{size,eligible:0}),0,1e-8);
    for (const m of D.markets) near(M.finished(s,v,market(m.id)),r.net*m.single,1e-7);
  }
  assert.ok(M.yearly(s,d,D.timing,B).finished[0]<0);
  assert.deepEqual(M.clean(s,{premium:"4.9",extra:"25",transfer:"34"}),d);
});

test("missing middle two, four and six comparison: central gains and shares of six", () => {
  const s = S("middle"), d = M.defaults(s);
  const [two, four, six] = s.law[0].options.map(o => M.finished(s, { ...d, size: o.id }, B));
  near(two, 644, .51); near(four, 3504, .51); near(six, 5483, .51);
  assert.equal(Math.round(100 * four / six), 64);
  assert.equal(Math.round(100 * two / six), 12);
});

test("missing middle extra-site explainer quotes the model's default counts", () => {
  const s = S("middle"), d = M.defaults(s), r = M.middleRun(s, d), text = s.assumptions.find(a => a.id === "activity").more(() => "");
  const pace = s.inputs.timing[d.pace].permits.reduce((a, b) => a + b, 0), ten = x => 10 * Math.round(x / 10);
  const projects = site => pace * s.inputs.grid[d.price][d.premium][d.size][site].reduce((a, b) => a + b, 0);
  const old = projects("residential"), vacant = projects("infill");
  for (const phrase of [`about ${ten(old + vacant)} extra projects`, `${ten(old)} replace`, `${ten(vacant)} are on vacant lots`,
    `about ${ten(r.channels.residential + r.channels.infill)} finished homes`]) assert.ok(text.includes(phrase), phrase);
});

test("missing middle matches R across legal limits, assumptions and years", {skip:modelOutputSkip}, () => {
  const s=S("middle"), dir="missing_middle/statewide/output/policy_";
  const settings={central:{},premium0:{premium:0},premium26:{premium:26},eligible50:{eligible:50},
    eligible100:{eligible:100},uptake25:{uptake:25},uptake75:{uptake:75},activity0:{activity:0},
    activity100:{activity:100},slow:{pace:"slow"},fast:{pace:"fast"},prices90:{price:"low"},prices110:{price:"high"}};
  for(const file of ["summary","annual","channels","sizes"]) {
    const rows=table(dir+file+".csv").filter(r=>settings[r.scenario]);
    if(file==="summary") assert.equal(rows.length,39);
    const sizes = new Map();
    for(const r of rows) {
      const v={...M.defaults(s),size:r.max_units,...settings[r.scenario]}, run=M.middleRun(s,v);
      if(file==="summary") {
        near(run.net,+r.net_finished_change,1e-6);
        near(M.result(s,v),+r.net_permit_change,1e-6);
      } else if(file==="annual") near(run.finished[r.year-2027],+r.net_stock_change,1e-6);
      else if(file==="sizes") {
        const key=[r.scenario,r.max_units,r.project_size].join("/");
        const row=sizes.get(key) ?? {actual:run.sizes[r.project_size],expected:0};
        row.expected+=Number(r.finished);
        sizes.set(key,row);
      }
      else if(file==="channels") near(run.channels[{"Additional vacant lots":"infill","Additional redevelopment":"residential","Planned switches":"planned"}[r.channel]],+r.finished,1e-6);
    }
    for(const {actual,expected} of sizes.values()) near(actual,expected,1e-6);
  }
});
test("displayed steps multiply, add, or subtract up to the result", () => {
  for (const s of D.scenarios) {
    const st = M.steps(s, M.defaults(s), B).filter(x => !x.context);
    const total = st.slice(1, -1).reduce((t, x) => x.op === "+" ? t + x.value : x.op === "−" ? t - x.value : t * x.value, st[0].value);
    near(total, st.at(-1).value, 0.01);
  }
});
test("range always contains the estimate", () => {
  for (const s of D.scenarios) for (const o of lawOptions(s)) {
    const e = M.estimate(s, { ...M.defaults(s), [s.law[0].id]: o.id }, B);
    assert.ok(e.low <= e.mid && e.mid <= e.high && e.low >= 0);
  }
});
test("more generous laws produce at least as many homes within a shared calibration", () => {
  for (const id of [ "tod", "fees", "middle"]) {
    const r = lawOptions(S(id)).map(o => at(id, { [S(id).law[0].id]: o.id }));
    assert.deepEqual(r, [...r].sort((a, b) => a - b));
  }
});
test("shared links cannot inject unknown or out-of-range settings", () => {
  const v = M.clean(S("tod"), { density: "<img>", effect: "high", demo: "-5" });
  assert.deepEqual(v, { density: "high", hubs: "include", commute: "off", effect: "high", carry: "same", pace: "upzonings" });
  const p = M.clean(S("parking"), { worth: "99", response: "abc", limited: "-5" });
  assert.deepEqual([p.worth, p.response, p.limited], [75, "linear", 0]);
});
test("rounding keeps two significant figures, and hundreds from 10,000 to 20,000", () => assert.deepEqual([7032, 491, 97250, 0.4, 9, 11189.9, 10919.4].map(M.roundish), [7000, 490, 97000, 0, 9, 11200, 10900]));

test("ADU scenarios match the pooled report and four-city closeout schedule", () => {
  const s = S("adu"), { scenarios, completionSharesByLag: shares } = s.inputs, d = M.defaults(s);
  const central = scenarios.central;
  assert.deepStrictEqual(s.inputs, require("../../prototypes/adu_uptake_benchmarks/output/statewide_scenarios.json"));
  const names = s.assumptions.find(c => c.id === "uptake").places;   // every observed place on the chart has a label
  assert.deepStrictEqual(s.inputs.observed.places.map(p => p.place).sort(), Object.keys(names).sort());
  const { places, california: ca } = s.inputs.observed;
  assert.ok(places.every(p => [p.rate, p.adjusted].every(x => x > 0 && x <= 30)), "every dot fits the chart's 0-30 axis");
  for (const b of [ca, ca.adjusted]) assert.ok(0 < b.low && b.low < b.median && b.median < b.high && b.high <= 30);
  assert.equal(d.uptake, "central");
  assert.equal(M.clean(s, { uptake: "1.92" }).uptake, "central");
  assert.equal(d.legal, s.inputs.legalShare);
  assert.equal(d.added, 100);
  assert.equal(s.assumptions.find(c => c.id === "added").min, 75);
  assert.equal(M.clean(s, { added: 50 }).added, 75);
  near(shares.reduce((a, b) => a + b), .947014, 1e-6);
  for (const [uptake, permits, finished] of [["low", 2642, 1819], ["central", 6269, 4317], ["high", 15197, 10464]]) {
    const v = M.clean(s, { ...d, uptake }), path = scenarios[uptake];
    near(at("adu", v), permits, .5);
    near(M.finished(s, v), finished, .5);
    near(M.aduPaths(s, { ...v, legal: 0 }).mature, path.gross, 1e-8);
    path.permits.forEach((_, i) => near(path.completions[i],
      shares.reduce((n, w, lag) => n + w * (path.permits[i - lag] ?? 0), 0), 1e-8));
  }
  near(M.aduPaths(s, d).mature, central.mature, 1e-8);
  near(M.aduPaths(s, { ...d, legal: 0 }).mature, central.gross, 1e-8);
  assert.ok(at("adu", { legal: 30 }) < at("adu"));
  near(M.finished(s, { ...d, added: 75 }), M.finished(s, d) * .75, 1e-8);
  near(at("adu", { added: 50 }), at("adu") / 2, 1e-8);
  near(M.finished(s, { ...d, added: 50 }), M.finished(s, d) / 2, 1e-8);
  central.permits.forEach((_, i) => near(central.completions[i],
    shares.reduce((n, w, lag) => n + w * (central.permits[i - lag] ?? 0), 0), 1e-8));
});

test("ADU response speed changes when permits arrive, not the full pace", () => {
  const s = S("adu"), d = M.defaults(s), { cases, central } = s.inputs.ramp, run = pace => M.aduPaths(s, { ...d, pace });
  assert.equal(d.pace, central);
  assert.deepStrictEqual(s.assumptions.find(c => c.id === "pace").options.map(o => o.id), ["slow", "fitted", "fast"]);
  s.inputs.scenarios.central.completions.forEach((n, i) => near(run(central).completions[i], n, 1e-8));
  for (const [pace, permits, finished] of [["slow", 4415, 2705], ["fitted", 6269, 4317], ["fast", 6622, 4643], ["immediate", 7358, 5339]]) {
    near(at("adu", { pace }), permits, .5); near(M.finished(s, { ...d, pace }), finished, .5);
    near(run(pace).mature, run(central).mature, 1e-9);
    assert.ok(M.steps(s, { ...d, pace }).every(x => x.value >= 0));
    const y = M.yearly(s, { ...d, pace }, D.timing), sum = a => a.reduce((n, x) => n + x, 0);
    near(sum(y.finished), M.finished(s, { ...d, pace }), 1e-8); near(sum(y.permits), at("adu", { pace }), 1e-8);
  }
  assert.equal(M.clean(s, { pace: "warp" }).pace, central);
});

test("transit eligibility filters work independently and together", () => {
  for (const density of ["mid", "high"]) {
    const permits = (hubs, commute) => at("tod", { density, hubs, commute });
    for (const hubs of ["include", "exclude"]) {
      let previous = permits(hubs, "off");
      for (const commute of ["10", "15", "20", "25", "30", "35", "40"]) {
        const n = permits(hubs, commute);
        assert.ok(n > 0 && n < previous);
        previous = n;
      }
    }
    for (const commute of ["off", "25"]) {
      assert.ok(permits("exclude", commute) < permits("include", commute));
    }
  }
});

test("the headline is net homes finished, compared with the baseline in the same units", () => {
  near(B.finished, (5503532 - 5452461) * 5 / 3, 1e-6);
  assert.equal(B.netPermits, undefined);
  for (const s of D.scenarios) {
    const d = M.defaults(s), e = M.estimate(s, d, B), p = M.estimate(s, d, B, "permits");
    near(e.mid, M.finished(s, d, B), 1e-9); near(p.mid, M.result(s, d, B), 1e-9);
    near(e.pct, e.mid / B.finished, 1e-12); assert.equal(p.pct, null);
    assert.ok(e.mid <= p.mid, `${s.id}: finished homes cannot exceed net permits`);
  }
});
test("year-by-year tables add up to the five-year totals", () => {
  for (const s of D.scenarios) for (const o of lawOptions(s)) {
    const v = { ...M.defaults(s), [s.law[0].id]: o.id }, y = M.yearly(s, v, D.timing), sum = a => a.reduce((x, z) => x + z, 0);
    near(sum(y.finished), M.finished(s, v, B), 1e-6); near(sum(y.permits), M.result(s, v, B), 1e-6);
    if (s.id === "middle") {
      assert.ok(y.finished[0] < 0 && y.finished[1] < 0 && y.finished[4] > 0);
      continue;
    }
    y.finished.forEach((n, i) => assert.ok(n >= 0 && (i === 0 || n >= y.finished[i - 1] - 1e-9), `${s.id}: finished homes should not fall from year to year`));
  }
});

test("the current market changes nothing, and each market multiplier moves only its own building type", () => {
  const cur = market("current");
  for (const s of D.scenarios) {
    const d = M.defaults(s);
    near(M.result(s, d, cur), M.result(s, d, B), 1e-9); near(M.finished(s, d, cur), M.finished(s, d, B), 1e-9);
    assert.deepEqual(M.steps(s, d, cur), M.steps(s, d, B));
  }
  const half = (single, multi) => ({ ...B, market: { window: "test", single, multi } });
  const both = id => { const s = S(id), d = M.defaults(s); return [M.result(s, d, B), M.finished(s, d, B), M.result(s, d, half(1, .5)), M.finished(s, d, half(1, .5)), M.result(s, d, half(.5, 1)), M.finished(s, d, half(.5, 1))]; };
  const [ap, af, ap1, af1, ap2, af2] = both("adu"); near(ap1, ap, 1e-9); near(af1, af, 1e-9); near(ap2, ap / 2, 1e-9); near(af2, af / 2, 1e-9);
  for (const id of ["tod", "parking"]) { const [p, f, p1, f1, p2, f2] = both(id); near(p1, p / 2, 1e-9); near(f1, f / 2, 1e-9); near(p2, p, 1e-9); near(f2, f, 1e-9); }
  const s = S("fees"), d = M.defaults(s), central = s.inputs.timing.central, t = s.inputs.runs[central].linear.main;
  const done = k => s.inputs.timing.cases[central][k].finished / s.inputs.timing.cases[central][k].permits;
  near(M.finished(s, d, half(1, .5)), (t.single.gross - t.single.demo) * done("single") + (t.multi.gross - t.multi.demo) * done("multi") / 2, 1e-6);
});
test("every market keeps the arithmetic and the year-by-year tables consistent", () => {
  for (const id of ["severe", "weak", "boom"]) {
    const b = market(id), sum = a => a.reduce((x, z) => x + z, 0);
    for (const s of D.scenarios) {
      const d = M.defaults(s), st = M.steps(s, d, b).filter(x => !x.context), y = M.yearly(s, d, D.timing, b);
      const total = st.slice(1, -1).reduce((t, x) => x.op === "+" ? t + x.value : x.op === "−" ? t - x.value : t * x.value, st[0].value);
      near(total, st.at(-1).value, 0.01);
      near(sum(y.permits), M.result(s, d, b), 1e-6); near(sum(y.finished), M.finished(s, d, b), 1e-6);
      const e = M.estimate(s, d, b); assert.ok(e.low <= e.mid && e.mid <= e.high);
    }
  }
});
// The figures printed in docs/POLICY_SCENARIO_COMPARISON.md and docs/MODEL_AND_ASSUMPTIONS.md.
test("ranges at default settings are the ones the documents give", () => {
  const printed = { adu: [1819, 10464], tod: [1414, 8412], parking: [8, 105], fees: [4291, 11044], middle: [906, 15051] };
  for (const s of D.scenarios) {
    const e = M.estimate(s, M.defaults(s), B);
    near(e.low, printed[s.id][0]); near(e.high, printed[s.id][1]);
  }
});
test("ranges match the combined outcome file, in finished homes and permits", { skip: modelOutputSkip }, () => {
  const ids = { ADUs: "adu", "Transit-oriented density (4-5 stories)": "tod", "Parking reduction": "parking", "Development fees ($25,000 cut)": "fees", "Missing Middle (up to six homes)": "middle" };
  const rows = table("outcomes_il/output/outcomes.csv");
  assert.equal(rows.length, 5);
  for (const r of rows) {
    const s = S(ids[r.scenario]), d = M.defaults(s), f = M.estimate(s, d, B), p = M.estimate(s, d, B, "permits");
    near(f.low, +r.finished_low, 0.6); near(f.high, +r.finished_high, 0.6); near(p.low, +r.permits_low, 0.6); near(p.high, +r.permits_high, 0.6);
  }
});
test("response speed moves the estimate and the range together, and never sets an end of the range", () => {
  for (const [id, slow] of [["tod", "slow"], ["fees", "caldera_johansson"], ["middle", "slow"]]) {
    const s = S(id), d = M.defaults(s), e = M.estimate(s, d, B), x = M.estimate(s, { ...d, pace: slow }, B);
    assert.ok(x.low < e.low && x.mid < e.mid && x.high < e.high);
    for (const o of s.range.ends) assert.ok(!("pace" in o));
  }
});
test("transit eligibility choices stay out of the range", () => {
  const s = S("tod"), d = M.defaults(s), e = M.estimate(s, d, B);
  const strict = M.finished(s, { ...d, hubs: "exclude", commute: "40" }, B);
  assert.ok(strict < e.low, "the strictest definition is a policy choice, not the low end");
});

test("transit timing offers a faster year-three ramp between fast and immediate", () => {
  const s = S("tod"), defaults = M.defaults(s), ramp = s.inputs.ramp.cases.quick3;
  assert.deepStrictEqual(ramp.pace, [0.5, 0.75, 1, 1, 1]);
  assert.ok(at("tod", { pace: "fast" }) < at("tod", { pace: "quick3" }));
  assert.ok(at("tod", { pace: "quick3" }) < at("tod", { pace: "immediate" }));
  assert.equal(M.clean(s, { ...defaults, pace: "linear" }).pace, defaults.pace);
});

test("driver rows stay in assumption order as selected settings change", () => {
  for (const [id, changes] of [["tod", { density: "mid", pace: "immediate" }],
    ["fees", { pace: "immediate" }]]) {
    const s = S(id), d = M.defaults(s);
    const original = M.drivers(s, d, B);
    const changed = M.drivers(s, { ...d, ...changes }, B);
    assert.deepStrictEqual(changed.map(x => x.control.id), original.map(x => x.control.id));
  }
});

test("parking chart translates driving rates into spaces remaining per 100 required", () => {
  const remaining = curve => [70, 90].map(d => Math.round(100 * (1 - M.parkingCut(curve, d))));
  assert.deepStrictEqual(remaining("central"), [69, 95]);
  assert.deepStrictEqual(remaining("sharp"), [70, 99]);
  assert.deepStrictEqual(remaining("gentle"), [73, 91]);
});

test("property tax funding uses the app baseline and resets to the fee grid", () => {
  const s = S("fees"), d = M.defaults(s);
  assert.deepStrictEqual(s.assumptions.find(c => c.id === "funding").options.map(o => o.id), ["none", "county"]);
  assert.equal(d.funding, "none");
  const county = M.clean(s, { ...d, funding: "county" });
  near(at("fees", county), 9875.179, .01);
  near(M.finished(s, county, B), 6986.400, .01);
  near(at("fees", { ...county, cut: 10 }), 1887.435, .01);
  assert.equal(at("fees", { ...county, cut: 0 }), 0);
  near(at("fees", { ...county, funding: "none" }), 10638.618, .01);
  assert.equal(M.clean(s, { ...d, funding: "state" }).funding, "none");
});

test("shared results match the app across markets, policy limits and ranges", { skip: modelOutputSkip }, () => {
  const markets = { "Severe downturn": "severe", Weak: "weak", Current: "current", "Multifamily boom": "boom" };
  const reforms = { ADUs: "adu", "Transit-oriented": "tod", Parking: "parking", Development: "fees", Missing: "middle" };
  const sizes = { "Up to two homes": "2", "Up to four homes": "4", "Up to six homes": "6" };
  const seen = new Set();
  for (const r of table("market_environment/output/results_table.csv")) {
    if (r.setting === "Current law") continue;
    const b = market(markets[r.market]), s = S(reforms[r.reform.split(" ")[0]]);
    const d = M.defaults(s);
    if (s.id === "middle") d.size = sizes[r.setting];
    const key = [b.market.id, s.id, d.size, r.case, r.year].join("/");
    assert.ok(!seen.has(key), key);
    seen.add(key);
    if (r.period === "year") {
      // Order the endpoints by five-year impact. The premium and uptake controls
      // move in opposite directions, and individual years can be negative.
      const ends = M.rangeFor(s, d).ends.map(o => ({ ...d, ...o }))
        .sort((a, z) => M.finished(s, a, b) - M.finished(s, z, b));
      const settings = { central: d, low: ends[0], high: ends[1] };
      const annual = M.yearly(s, settings[r.case], D.timing, b);
      for (const unit of ["permits", "finished"]) {
        const value = annual[unit][Number(r.year) - 2027];
        assert.ok(Math.abs(value - Number(r["additional_net_" + unit])) < .01,
          key + " " + unit + " " + value + " vs " + r["additional_net_" + unit]);
      }
      continue;
    }
    const endpoint = r.case === "central" ? "mid" : r.case;
    for (const [unit, base] of [["permits", null], ["finished", b.finished]]) {
      if (unit === "finished") near(base, +r["baseline_net_" + unit], .001);
      const estimate = M.estimate(s, d, b, unit)[endpoint];
      assert.ok(Math.abs(estimate - +r["additional_net_" + unit]) < .5, key + " " + unit + " " + estimate + " vs " + r["additional_net_" + unit]);
    }
  }
  assert.equal(seen.size, 4 * 7 * 3 * 6);
});

test("parking lists state law first and offers three vehicle ratios", () => {
  const s = S("parking"), controls = M.assumptionControls(s);
  assert.equal(controls[0].id, "start");
  assert.equal(M.drivers(s, M.defaults(s), B)[0].control.id, "start");
  assert.deepEqual(controls.find(c => c.id === "minimum").options.map(o => o.id), ["low", "vehicles", "high"]);
  assert.equal(M.defaults(s).minimum, "vehicles");
  assert.equal(M.clean(s, { minimum: "flat" }).minimum, "vehicles");
});

test("missing middle eligibility uses the local checks and scales both endpoints", () => {
  const s = S("middle"), a = s.assumptions.find(x => x.id === "eligible");
  assert.deepEqual([a.min, a.value, a.max], [50, 75, 100]);
  for (const [eligible, homes] of [[50, 3656], [75, 5483], [100, 7311]]) {
    near(M.finished(s, { ...M.defaults(s), eligible }, B), homes, .51);
  }
  const explanation = a.more(() => "");
  for (const phrase of ["Chicago", "1,787", "67%", "Naperville", "258", "59%"]) assert.ok(explanation.includes(phrase));
});

test("shared settings follow the same steps as the visible controls", () => {
  assert.equal(M.clean(S("fees"), { fee: "20499" }).fee, 20000);
  assert.equal(M.clean(S("fees"), { cut: "12.6" }).cut, 13);
  assert.equal(M.clean(S("fees"), { fee: "  " }).fee, 50000);
  assert.equal(M.clean(S("adu"), { legal: "7.4" }).legal, 7.5);
  assert.equal(M.clean(S("adu"), { added: "83" }).added, 85);
  for (const s of D.scenarios) assert.deepEqual(M.clean(s, M.defaults(s)), M.defaults(s));
});
