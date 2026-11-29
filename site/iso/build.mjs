import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import * as k from "./kit/iso-kit.mjs";
import { frameAlong, disc, ringBand } from "./kit/lathe.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.resolve(HERE, "../assets/iso");

const W = 700;
const H = 430;

const PLATE = { x: -158, y: -104, w: 316, d: 208, r: 10 };
const PLATE_H = 14;
const FOOT_H = 6;

const DECK = { x: -124, y: -64, w: 154, d: 128, r: 6 };
const DECK_Z = 30;
const DECK_H = 7;
const DECK_TOP = DECK_Z + DECK_H;

const LOAD_PLATE = { x: -96, y: -36, w: 96, d: 72, r: 5 };
const STACK = { x: -48, y: 0 };
const WEIGHT_R = 27;

const GAUGE = { x: 57, z: 116, r: 39, y0: 0, y1: 19 };
const FACE_Y = GAUGE.y1 + 0.7;

const SPRINGS = [
  { x: -112, y: -52 },
  { x: -112, y: 52 },
  { x: 18, y: -52 },
  { x: 18, y: 52 },
];

const P = k.fitProjection(
  [
    ...k.boxCorners(PLATE, -PLATE_H - FOOT_H, 0),
    [GAUGE.x + GAUGE.r, 0, GAUGE.z + GAUGE.r + 10],
    [GAUGE.x - GAUGE.r, 0, GAUGE.z + GAUGE.r + 10],
    [STACK.x + WEIGHT_R, 0, 84],
    [STACK.x - WEIGHT_R, 0, 84],
  ],
  W,
  H,
  { pad: 20, azimuth: 45, elevation: 29 }
);

const at = (point) => k.iso(point, P);
const S = (paths, style) => k.solidSvg(paths, style);
const L = (d, style) => k.lineSvg(d, style);
const D = (points, style) => k.dotsSvg(points, style);
const byDepth = (points) => [...points].sort((a, b) => k.depthOf([a[0], a[1], 0], P) - k.depthOf([b[0], b[1], 0], P));

const DEG = Math.PI / 180;
const angleAt = (load) => (210 - 240 * (load / 100)) * DEG;
const facePoint = (radius, angle, y = FACE_Y) =>
  at([GAUGE.x + Math.cos(angle) * radius, y, GAUGE.z + Math.sin(angle) * radius]);

function springPath(cx, cy, z0, z1, radius, turns) {
  const count = Math.round(turns * 20);
  const points = [];
  for (let index = 0; index <= count; index++) {
    const share = index / count;
    const angle = share * turns * Math.PI * 2;
    points.push(at([cx + radius * Math.cos(angle), cy + radius * Math.sin(angle), z0 + (z1 - z0) * share]));
  }
  return k.pathOf(points);
}

function needlePath(load) {
  const angle = angleAt(load);
  const hub = [GAUGE.x, FACE_Y + 0.2, GAUGE.z];
  const tip = [GAUGE.x + Math.cos(angle) * 30, FACE_Y + 0.2, GAUGE.z + Math.sin(angle) * 30];
  const tail = [GAUGE.x - Math.cos(angle) * 6, FACE_Y + 0.2, GAUGE.z - Math.sin(angle) * 6];
  return k.pathOf([at(tail), at(hub), at(tip)]);
}

/* ---------------- Base ---------------- */

function base() {
  const out = [`<path class="iso-halo" d="${k.haloOf(PLATE, -PLATE_H - FOOT_H, PLATE_H, P)}"/>`];
  for (const [x, y] of byDepth(k.corners(PLATE, 24))) {
    out.push(S(k.cylinder(x, y, 9, -PLATE_H - FOOT_H, 2.2, P, 32), { tone: "lo" }));
    out.push(S(k.cylinder(x, y, 7, -PLATE_H - FOOT_H + 2.2, FOOT_H - 2.2, P, 32), { tone: "mid" }));
  }
  out.push(S(k.slabOf(PLATE, -PLATE_H, PLATE_H, P, 10, 1.6), { tone: "mid" }));
  out.push(L(k.planOutline(k.insetPlan(PLATE, 5), 0, P), { tone: "lo" }));
  out.push(L(k.planOutline(k.insetPlan(PLATE, 9), -2, P), { tone: "faint" }));

  const screws = k.corners(PLATE, 12);
  out.push(L(screws.map(([x, y]) => k.ring(x, y, 2.4, 0, P, 18)).join(""), { tone: "lo" }));
  out.push(D(screws.map(([x, y]) => at([x, y, 0])), { size: 0.5 }));

  // Ruler strip along the front edge.
  const strip = { x: -142, y: PLATE.y + PLATE.d - 16, w: 284, d: 8, r: 1.5 };
  out.push(S(k.slabOf(strip, 0, 0.8, P, 3), { tone: "lo", crease: "none" }));
  const ticks = k.topTicks(strip.x + 4, strip.x + strip.w - 4, 4, 5, strip.y + 1.1, 0.9, [2.4, 4.6], P);
  out.push(L(ticks.minor, { tone: "lo" }), L(ticks.major, { tone: "mid" }));
  out.push(D([at([strip.x + 2, strip.y + 4, 0.8]), at([strip.x + strip.w - 2, strip.y + 4, 0.8])], { size: 0.45 }));

  // Engraved label plate.
  const label = { x: -142, y: 62, w: 58, d: 18, r: 2.5 };
  out.push(S(k.slabOf(label, 0, 1.4, P, 5, 0.5), { tone: "hi", crease: "lo" }));
  out.push(L(k.planOutline(k.insetPlan(label, 2.4), 1.4, P), { tone: "faint" }));
  out.push(
    k.faceTextSvg(k.topMatrix([label.x + label.w / 2, label.y + label.d / 2 + 1.4], 1.45, P), "LOADHOLD", {
      size: 3.1,
      tone: "lo",
      anchor: "middle",
    })
  );
  out.push(
    k.faceTextSvg(k.topMatrix([label.x + label.w / 2, label.y + label.d / 2 + 5.4], 1.45, P), "0 — 100", {
      size: 1.9,
      tone: "faint",
      anchor: "middle",
    })
  );

  // Spirit level.
  const bubble = { x: -52, y: 64, w: 30, d: 10, r: 4.5 };
  out.push(S(k.slabOf(bubble, 0, 2.6, P, 8, 0.6), { tone: "mid" }));
  out.push(L(k.planOutline(k.insetPlan(bubble, 2), 2.6, P, 8), { tone: "faint" }));
  out.push(L(k.ring(bubble.x + bubble.w / 2, bubble.y + bubble.d / 2, 2.2, 2.65, P, 18), { tone: "lo" }));
  out.push(D([at([bubble.x + bubble.w / 2, bubble.y + bubble.d / 2, 2.65])], { size: 0.55, tone: "mid" }));

  // Access hatch on the base deck.
  const hatch = { x: 62, y: 32, w: 62, d: 48, r: 3 };
  out.push(S(k.slabOf(hatch, 0, 1.8, P, 5, 0.5), { tone: "mid", crease: "lo" }));
  out.push(L(k.planOutline(k.insetPlan(hatch, 3.2), 1.8, P), { tone: "faint" }));
  out.push(D(k.corners(hatch, 7).map(([x, y]) => at([x, y, 1.8])), { size: 0.42 }));
  for (let n = 0; n < 4; n++) {
    out.push(L(k.lineOnTop([hatch.x + 12, hatch.y + 12 + n * 6], [hatch.x + 50, hatch.y + 12 + n * 6], 1.85, P), { tone: "faint" }));
  }

  // Maker's badge and a second instruction plate.
  out.push(L(k.ring(-128, 36, 7.4, 0.3, P, 30), { tone: "lo" }));
  out.push(L(k.ring(-128, 36, 4.4, 0.3, P, 24), { tone: "faint" }));
  out.push(D([at([-128, 36, 0.3])], { size: 0.6, tone: "mid" }));
  const plate2 = { x: 62, y: -84, w: 62, d: 20, r: 2.5 };
  out.push(S(k.slabOf(plate2, 0, 1.2, P, 5, 0.4), { tone: "hi", crease: "lo" }));
  out.push(L(k.planOutline(k.insetPlan(plate2, 2.2), 1.2, P), { tone: "faint" }));
  for (let n = 0; n < 3; n++) {
    out.push(L(k.lineOnTop([plate2.x + 6, plate2.y + 6 + n * 4], [plate2.x + 40 + n * 5, plate2.y + 6 + n * 4], 1.25, P), { tone: "faint" }));
  }

  return out.join("");
}

/* ---------------- Deck and springs ---------------- */

function springs() {
  const out = [];
  SPRINGS.forEach((spring, index) => {
    out.push(S(k.cylinder(spring.x, spring.y, 1.6, 0, DECK_Z - 1, P, 14), { tone: "lo", crease: "none" }));
    out.push(S(k.cylinder(spring.x, spring.y, 6.2, 0, 2.6, P, 24), { tone: "mid" }));
    out.push(`<path class="iso-line" data-tone="mid" data-rig-spring="${index}" d="${springPath(spring.x, spring.y, 2.6, DECK_Z - 3, 5.2, 6)}"/>`);
    out.push(S(k.cylinder(spring.x, spring.y, 6.2, DECK_Z - 3, 2.4, P, 24), { tone: "mid" }));
  });
  return out.join("");
}

function deck() {
  const out = [];
  out.push(S(k.slabOf(DECK, DECK_Z, DECK_H, P, 8, 1.1), { tone: "mid" }));
  out.push(L(k.planOutline(k.insetPlan(DECK, 4), DECK_TOP, P), { tone: "faint" }));
  const screws = k.corners(DECK, 10);
  out.push(L(screws.map(([x, y]) => k.ring(x, y, 2.1, DECK_TOP, P, 16)).join(""), { tone: "lo" }));
  out.push(D(screws.map(([x, y]) => at([x, y, DECK_TOP])), { size: 0.45 }));

  out.push(S(k.slabOf(LOAD_PLATE, DECK_TOP, 2.2, P, 6, 0.6), { tone: "hi" }));
  out.push(L(k.planOutline(k.insetPlan(LOAD_PLATE, 3.5), DECK_TOP + 2.2, P), { tone: "faint" }));
  out.push(D(k.corners(LOAD_PLATE, 7).map(([x, y]) => at([x, y, DECK_TOP + 2.2])), { size: 0.42 }));

  // Weight stack. The top plate is the one the reader should watch.
  const heights = [9.4, 10.2, 9.8, 10.6, 11.4];
  let z = DECK_TOP + 2.2;
  const radii = [26, 24.4, 27.2, 25.2, 28.2];
  const offsets = [[0, 0], [0.7, -0.4], [-0.5, 0.6], [0.4, 0.4], [0, 0]];
  heights.forEach((height, index) => {
    const top = index === heights.length - 1;
    const cx = STACK.x + offsets[index][0];
    const cy = STACK.y + offsets[index][1];
    const radius = radii[index];
    out.push(
      S(k.cylinder(cx, cy, radius, z, height, P, 64, top ? 1.2 : 0.8), {
        tone: top ? "hi" : index % 2 ? "hi" : "mid",
        crease: "lo",
        lit: top,
      })
    );
    out.push(L(k.sideArc(cx, cy, radius, z + height * 0.45, P, 30), { tone: "faint" }));
    if (top) {
      out.push(L(k.ring(cx, cy, radius - 3.4, z + height, P, 64), { tone: "faint" }));
      out.push(L(k.ring(cx, cy, radius - 7.2, z + height, P, 64), { tone: "faint" }));
      out.push(L(k.ring(cx, cy, 7.4, z + height, P, 32), { tone: "lo" }));
      const [hx, hy] = at([cx, cy, z + height]);
      out.push(`<circle cx="${hx.toFixed(1)}" cy="${hy.toFixed(1)}" r="4.6" fill="var(--anatomy-shade-0)" opacity="0.85"/>`);
      out.push(L(k.ring(cx, cy, 2.2, z + height, P, 18), { tone: "mid" }));
      // Four grip notches on the top face.
      for (let n = 0; n < 4; n++) {
        const a = (n / 4) * Math.PI * 2 + Math.PI / 4;
        const from = [cx + Math.cos(a) * (radius - 15), cy + Math.sin(a) * (radius - 15)];
        const to = [cx + Math.cos(a) * (radius - 7), cy + Math.sin(a) * (radius - 7)];
        out.push(L(k.onTop([from, to], z + height, P), { tone: "faint" }));
        out.push(D([at([from[0], from[1], z + height])], { size: 0.4, tone: "faint" }));
      }
    }
    z += height + 1.3;
  });

  return out.join("");
}

/* ---------------- Gauge ---------------- */

function gauge() {
  const out = [];

  // Column from the base to the gauge.
  out.push(S(k.slabOf({ x: 40, y: -36, w: 38, d: 28, r: 4 }, 0, 72, P, 5, 0.8), { tone: "mid" }));
  out.push(L(k.planOutline(k.insetPlan({ x: 40, y: -36, w: 38, d: 28, r: 4 }, 4), 72, P), { tone: "faint" }));
  out.push(L(k.planOutline(k.insetPlan({ x: 40, y: -36, w: 38, d: 28, r: 4 }, 4), 1, P), { tone: "faint" }));
  out.push(D([[46, -30], [72, -30], [46, -12], [72, -12]].map(([x, y]) => at([x, y, 72])), { size: 0.45 }));

  // Recessed panels and bolts on the column.
  out.push(L(k.planOutline(k.insetPlan({ x: 44, y: -33, w: 30, d: 22, r: 2 }, 3), 40, P), { tone: "faint" }));
  for (let n = 0; n < 4; n++) {
    const z = 15 + n * 6;
    const slot = k.pathOf([
      at([46, -8.1, z]),
      at([72, -8.1, z]),
      at([72, -8.1, z + 1.7]),
      at([46, -8.1, z + 1.7]),
    ], true);
    out.push(`<path class="iso-shade" data-shade="0" d="${slot}"/>`);
    out.push(L(slot, { tone: "lo" }));
  }
  out.push(D([[47, -8.1, 60], [71, -8.1, 60], [47, -8.1, 8], [71, -8.1, 8]].map((p) => at(p)), { size: 0.5 }));

  // Rack teeth on the column face.
  const rackX = 59;
  for (let z = 38; z < 70; z += 3.2) {
    out.push(L(k.pathOf([at([rackX - 3.2, 0.2, z]), at([rackX + 3.2, 0.2, z])]), { tone: "faint" }));
  }
  out.push(S(k.slabOf({ x: rackX - 4.4, y: 0, w: 8.8, d: 2.2, r: 0.8 }, 34, 38, P, 3, 0.3), { tone: "hi", crease: "lo" }));

  // Bracket under the case.
  out.push(S(k.slabOf({ x: 32, y: -20, w: 50, d: 20, r: 2.5 }, 68, 9, P, 4, 0.6), { tone: "mid" }));
  out.push(D([[38, -14], [76, -14], [38, -4], [76, -4]].map(([x, y]) => at([x, y, 77])), { size: 0.45 }));

  const F = frameAlong([GAUGE.x, GAUGE.y0, GAUGE.z], [0, 1, 0]);

  // Case.
  out.push(S(disc(0, GAUGE.y1, GAUGE.r, F, P, { bevel: 1.3, steps: 96 }), { tone: "hi" }));
  out.push(S(ringBand(GAUGE.y1, GAUGE.y1 + 2.2, GAUGE.r - 4, GAUGE.r, F, P, { steps: 96 }), { tone: "hi", crease: "lo" }));

  // Face rings.
  out.push(L(k.pathOf(facePoints(GAUGE.r - 3.4)), { tone: "lo" }));
  out.push(L(k.pathOf(facePoints(GAUGE.r - 8.2)), { tone: "faint" }));

  // Ticks: 0 at lower-left, 100 at lower-right.
  const minor = [];
  const major = [];
  const steps = 40;
  for (let index = 0; index <= steps; index++) {
    const load = (index / steps) * 100;
    const angle = angleAt(load);
    const isMajor = index % 5 === 0;
    const radius = isMajor ? 30.5 : 32.2;
    const points = [facePoint(radius, angle), facePoint(GAUGE.r - 3.8, angle)];
    (isMajor ? major : minor).push(k.pathOf(points));
  }
  out.push(L(minor.map((d) => d).join(""), { tone: "lo" }));
  out.push(L(major.map((d) => d).join(""), { tone: "mid" }));

  // Red budget arc from 80 to 100.
  const arc = [];
  for (let index = 0; index <= 18; index++) {
    arc.push(facePoint(GAUGE.r - 6.6, angleAt(80 + (index / 18) * 20)));
  }
  out.push(`<path class="iso-line rig-arc" data-tone="red" d="${k.pathOf(arc)}" style="stroke-width:2.2"/>`);

  // Needle and hub.
  out.push(`<path class="iso-line rig-needle" data-tone="lit" d="${needlePath(64)}"/>`);
  out.push(D([facePoint(GAUGE.r - 5.2, angleAt(0)), facePoint(GAUGE.r - 5.2, angleAt(100))], { size: 0.58, tone: "mid" }));
  out.push(S(disc(GAUGE.y1 - 0.4, GAUGE.y1 + 1.6, 2.6, F, P, { steps: 24 }), { tone: "mid" }));
  out.push(L(k.pathOf(facePoints(3.4)), { tone: "lo" }));

  // Zero-adjust knob on the upper rim.
  out.push(S(k.cylinder(GAUGE.x - 19, 2, 6.2, GAUGE.z + 30, 5, P, 32), { tone: "mid" }));
  out.push(L(k.knurl(GAUGE.x - 19, 2, 6.2, GAUGE.z + 30, GAUGE.z + 35, 36, P), { tone: "lo" }));
  out.push(L(k.lineOnTop([GAUGE.x - 19, 2], [GAUGE.x - 19, 8], GAUGE.z + 35, P), { tone: "hi" }));
  out.push(D([at([GAUGE.x - 19, 2, GAUGE.z + 35])], { size: 0.5, tone: "hi" }));

  // Warning lamp on top.
  out.push(S(k.cylinder(GAUGE.x + 20, 4, 4.2, GAUGE.z + GAUGE.r - 2, 4, P, 28), { tone: "mid" }));
  out.push(L(k.ring(GAUGE.x + 20, 4, 4.2, GAUGE.z + GAUGE.r + 2, P, 28), { tone: "lo" }));
  const [lx, ly] = at([GAUGE.x + 20, 4, GAUGE.z + GAUGE.r + 2]);
  out.push(`<circle class="rig-lamp" data-rig-lamp cx="${lx.toFixed(1)}" cy="${ly.toFixed(1)}" r="2.1"/>`);

  return out.join("");
}

function facePoints(radius) {
  const points = [];
  for (let index = 0; index <= 64; index++) {
    points.push(facePoint(radius, (index / 64) * Math.PI * 2));
  }
  return points;
}

/* ---------------- Assemble ---------------- */

const svg = k.figureSvg({
  width: W,
  height: H,
  label:
    "An isometric bench load scale. A stack of five weight plates rests on a sprung platform; four coil springs sit on a heavy base plate with feet, a ruler and an engraved label. A column at the right carries a round dial indicator with a needle, a red 80-to-100 arc, a zero knob and a warning lamp.",
  body: [
    base(),
    springs(),
    `<g data-rig-deck>${deck()}</g>`,
    gauge(),
  ],
});

/* ---------------- Live behaviour ---------------- */

const live = `
const P = ${JSON.stringify(P)};
const G = ${JSON.stringify(GAUGE)};
const SPRINGS = ${JSON.stringify(SPRINGS)};
const DECK_Z = ${DECK_Z};
const FACE_Y = ${FACE_Y};
const SINK = 11;
const DEG = Math.PI / 180;
const iso = ([x, y, z]) => {
  const a = P.azimuth * DEG, e = P.elevation * DEG;
  const k = P.scale * Math.sqrt(1.6);
  return [P.origin[0] + (x * Math.sin(a) - y * Math.cos(a)) * k, P.origin[1] + ((x * Math.cos(a) + y * Math.sin(a)) * Math.sin(e) - z * Math.cos(e)) * k];
};
const pathOf = (points) => points.map(([x, y], index) => (index ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1)).join("");
const angleAt = (load) => (210 - 240 * (load / 100)) * DEG;
const facePoint = (radius, angle) => iso([G.x + Math.cos(angle) * radius, FACE_Y + 0.2, G.z + Math.sin(angle) * radius]);
const needleAt = (load) => {
  const angle = angleAt(load);
  return pathOf([iso([G.x - Math.cos(angle) * 6, FACE_Y + 0.2, G.z - Math.sin(angle) * 6]), iso([G.x, FACE_Y + 0.2, G.z]), iso([G.x + Math.cos(angle) * 30, FACE_Y + 0.2, G.z + Math.sin(angle) * 30])]);
};
const springAt = (cx, cy, z1) => {
  const count = 120, points = [];
  for (let index = 0; index <= count; index++) {
    const share = index / count, angle = share * 6 * Math.PI * 2;
    points.push(iso([cx + 5.2 * Math.cos(angle), cy + 5.2 * Math.sin(angle), 2.6 + (z1 - 2.6) * share]));
  }
  return pathOf(points);
};
const stage = document.querySelector("[data-rig]");
if (stage) {
  const svg = stage.querySelector("svg");
  const deck = svg.querySelector("[data-rig-deck]");
  const needle = svg.querySelector(".rig-needle");
  const lamp = svg.querySelector("[data-rig-lamp]");
  const readout = document.querySelector("[data-readout]");
  const springs = [...svg.querySelectorAll("[data-rig-spring]")];
  const drop = iso([0, 0, 0])[1] - iso([0, 0, 1])[1];
  const still = matchMedia("(prefers-reduced-motion: reduce)");
  let load = 64, target = 64, visible = false, frame = 0, last = 0, clock = 0, touring = true, idle = 0;
  const tour = (t) => [64, 34, 58, 86, 96, 46][Math.floor(t / 2.8) % 6];
  const clamp = (value, low, high) => Math.min(high, Math.max(low, value));
  const draw = () => {
    const sink = (load / 100) * SINK;
    deck.setAttribute("transform", "translate(0 " + (sink * drop).toFixed(2) + ")");
    needle.setAttribute("d", needleAt(load));
    springs.forEach((spring, index) => {
      const spec = SPRINGS[index];
      spring.setAttribute("d", springAt(spec.x, spec.y, DECK_Z - sink));
    });
    const warn = load >= 80;
    lamp.style.fill = warn ? "var(--anatomy-red)" : "var(--anatomy-green)";
    lamp.style.opacity = warn ? "1" : "0.65";
    if (readout) readout.textContent = "load " + Math.round(load) + "/100 · " + (warn ? "over budget" : "5 processes");
    stage.setAttribute("aria-valuenow", String(Math.round(load)));
    stage.setAttribute("aria-valuetext", (warn ? "over budget, " : "") + "load " + Math.round(load) + " of 100");
  };
  const tick = (now) => {
    const dt = last ? Math.min((now - last) / 1000, 1 / 30) : 1 / 60;
    last = now;
    if (touring) { clock += dt; target = tour(clock); }
    const ease = still.matches ? 1 : 1 - Math.exp(-dt / 0.32);
    load += (target - load) * ease;
    if (Math.abs(target - load) < 0.05) load = target;
    draw();
    const settled = !touring && load === target;
    frame = visible && !settled ? requestAnimationFrame(tick) : 0;
  };
  const run = () => { if (!frame && visible) { last = 0; frame = requestAnimationFrame(tick); } };
  const steer = (next) => {
    touring = false; target = clamp(next, 0, 100);
    clearTimeout(idle);
    idle = setTimeout(() => { touring = !still.matches; clock = 0; run(); }, 3800);
    run();
  };
  new IntersectionObserver((entries) => {
    visible = entries[entries.length - 1].isIntersecting;
    if (visible) run();
  }, { rootMargin: "140px 0px" }).observe(stage);
  if (still.matches) touring = false;
  stage.addEventListener("pointermove", (event) => {
    const box = svg.getBoundingClientRect();
    steer(clamp((event.clientX - box.left) / box.width, 0, 1) * 100);
  });
  stage.addEventListener("focus", () => stage.classList.add("is-live"));
  stage.addEventListener("blur", () => stage.classList.remove("is-live"));
  stage.addEventListener("keydown", (event) => {
    const step = event.shiftKey ? 10 : 4;
    if (event.key === "ArrowRight" || event.key === "ArrowUp") { event.preventDefault(); steer(target + step); }
    if (event.key === "ArrowLeft" || event.key === "ArrowDown") { event.preventDefault(); steer(target - step); }
    if (event.key === "Home") { event.preventDefault(); steer(0); }
    if (event.key === "End") { event.preventDefault(); steer(100); }
  });
  draw();
  if (!still.matches) run();
}
`;

const svgOut = svg
  .replace("<svg", '<svg data-rig-svg="1"')
  .replace('role="img"', 'role="img" aria-live="off"');

const fragment = k.plateHtml({
  fig: "Fig 1",
  title: "The load rig",
  hint: "Hover or focus to load the rig",
  readout: "load 64/100 · 5 processes",
  keys: [
    { mark: "lit", label: "The top plate: the process that tips the session over budget" },
    { mark: "raised", label: "Five process weights, four springs and a dial indicator" },
    { mark: "red", label: "The red arc at 80–100 is the budget line" },
  ],
  caption:
    "A bench load scale, not a screenshot. Each weight is a process in one agent session; the stack compresses four springs, the deck sinks, and the needle sweeps into the red arc as the load passes 80/100. It is the idea behind the Loadhold score, drawn as a machine.",
  body: `<div class="iso-stage" data-rig tabindex="0" role="slider" aria-label="Load rig: hover or use the arrow keys to change the load" aria-valuemin="0" aria-valuemax="100" aria-valuenow="64" aria-valuetext="load 64 of 100">${svgOut}</div>`,
});

const css = `${k.ISO_CSS}
/* ---- Loadhold site integration ---- */
.iso-plate {
  border-radius: 22px;
  border: 1px solid var(--line);
  background:
    radial-gradient(120% 90% at 50% -10%, color-mix(in srgb, var(--blue) 8%, transparent), transparent 62%),
    var(--surface);
  box-shadow: 0 30px 80px -42px rgba(11, 18, 32, 0.38);
  padding: 58px 26px 60px;
}
.iso-plate-corners { inset: 22px 24px; }
.iso-plate-corner { font-size: 10px; }
.iso-stage { cursor: ew-resize; user-select: none; -webkit-user-select: none; outline: none; border-radius: 14px; }
.iso-stage:focus-visible { box-shadow: 0 0 0 2px var(--blue); }
.iso-stage.is-live { cursor: grabbing; }
.rig-needle { stroke-width: 1.5; }
.rig-lamp { transition: fill .25s ease, opacity .25s ease; }
.iso-legend { margin-top: 14px; }
.iso-keys { gap: 8px 20px; }
.iso-caption { max-width: 78ch; }
html[data-theme="light"] .iso {
  --anatomy-card: #fffdf8;
  --anatomy-paper: #fffdf8;
  --anatomy-face: #fffdf8;
  --anatomy-top: #fffdf8;
  --anatomy-shade-0: #d6ccb9;
  --anatomy-shade-1: #e3dbc9;
  --anatomy-shade-2: #ede6d8;
  --anatomy-shade-3: #f5f0e6;
  --anatomy-lit-top: #eaf2ff;
  --anatomy-lit-shade: #dce8fb;
  --anatomy-hi: #1b2434;
  --anatomy-mid: #6f7789;
  --anatomy-lo: #b7ae9c;
  --anatomy-faint: #ddd5c6;
  --anatomy-lit: #0a6cff;
  --anatomy-dot: #2a3342;
  --anatomy-red: #d33a3a;
  --anatomy-green: #0c9463;
  --anatomy-blue: #0a6cff;
  --anatomy-halo: #b4a992;
  --anatomy-halo-opacity: .34;
  --anatomy-text: #5d6577;
  --anatomy-strong: #0b1220;
  --anatomy-muted: #8a91a1;
}
html[data-theme="dark"] .iso {
  --anatomy-card: #0f1624;
  --anatomy-paper: #0f1624;
  --anatomy-face: #182133;
  --anatomy-top: #1a2437;
  --anatomy-shade-0: #070b12;
  --anatomy-shade-1: #0b111d;
  --anatomy-shade-2: #101828;
  --anatomy-shade-3: #162033;
  --anatomy-lit-top: #2a3f5f;
  --anatomy-lit-shade: #1d2b42;
  --anatomy-hi: #eef3fb;
  --anatomy-mid: #9aa6bb;
  --anatomy-lo: #4f5f79;
  --anatomy-faint: #2c3a52;
  --anatomy-lit: #4b9aff;
  --anatomy-dot: #e8edf5;
  --anatomy-red: #ff6b61;
  --anatomy-green: #35d08d;
  --anatomy-blue: #4b9aff;
  --anatomy-halo: #000000;
  --anatomy-halo-opacity: .86;
  --anatomy-text: #a1a9ba;
  --anatomy-strong: #f1f4f9;
  --anatomy-muted: #6c7589;
}
@media (max-width: 620px) {
  .iso-plate { padding: 50px 12px 64px; }
  .iso-plate-corners { inset: 18px 16px; }
  .iso-plate .iso-svg { max-height: none; }
}
`;

fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync(path.join(HERE, "rig.svg"), svgOut);
fs.writeFileSync(path.join(OUT, "rig.js"), live);
fs.writeFileSync(path.join(HERE, "rig-fragment.html"), fragment);
fs.writeFileSync(path.join(OUT, "iso.css"), css);

// Standalone page for review.
const page = k.pageHtml({
  title: "Loadhold load rig",
  theme: "light",
  body: k.plateHtml({
    fig: "Fig 1",
    title: "The load rig",
    hint: "Hover or focus to load the rig",
    readout: "load 64/100 · 5 processes",
    keys: [
      { mark: "lit", label: "The top plate: the process that pushes the session over budget" },
      { mark: "raised", label: "Five process weights, four springs and a dial indicator" },
      { mark: "red", label: "The red arc at 80–100 is the budget line" },
    ],
    caption:
      "A bench load scale. Each weight is a process in one agent session; the stack compresses four springs, the deck sinks, and the needle sweeps toward the red zone as the load passes 80/100. The gauge is an analogy for the Loadhold score, not a measurement of this Mac.",
    body: `<div class="iso-stage" data-rig tabindex="0" role="slider" aria-label="Load rig: arrow keys change the load" aria-valuemin="0" aria-valuemax="100" aria-valuenow="64" aria-valuetext="load 64 of 100">${svgOut}</div>`,
  }),
  script: live,
});
fs.writeFileSync(path.join(HERE, "rig-test.html"), page);

console.log("wrote", path.join(HERE, "rig.svg"));
console.log("wrote", path.join(OUT, "rig.js"));
console.log("wrote", path.join(HERE, "rig-fragment.html"));
console.log("wrote", path.join(OUT, "iso.css"));
console.log("wrote", path.join(HERE, "rig-test.html"));
