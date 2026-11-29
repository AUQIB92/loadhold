
const P = {"origin":[350,239.49504079391227],"scale":1.2561460489344507,"azimuth":45,"elevation":29};
const G = {"x":57,"z":116,"r":39,"y0":0,"y1":19};
const SPRINGS = [{"x":-112,"y":-52},{"x":-112,"y":52},{"x":18,"y":-52},{"x":18,"y":52}];
const DECK_Z = 30;
const FACE_Y = 19.7;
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
