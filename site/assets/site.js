(() => {
  "use strict";

  // Theme
  const root = document.documentElement;
  const themeButton = document.querySelector("[data-theme-toggle]");
  const sun = `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/></svg>`;
  const moon = `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M21 12.8A8.5 8.5 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8Z"/></svg>`;
  function paintTheme() {
    if (!themeButton) return;
    const dark = root.dataset.theme === "dark";
    themeButton.innerHTML = dark ? sun : moon;
    themeButton.setAttribute("aria-label", dark ? "Switch to light theme" : "Switch to dark theme");
  }
  function setTheme(value) {
    root.dataset.theme = value;
    try { localStorage.setItem("loadhold-theme", value); } catch (_) {}
    paintTheme();
  }
  paintTheme();
  themeButton?.addEventListener("click", () => setTheme(root.dataset.theme === "dark" ? "light" : "dark"));

  // Nav
  const nav = document.querySelector("[data-nav]");
  const menuButton = document.querySelector("[data-menu-toggle]");
  const onScroll = () => nav?.classList.toggle("scrolled", window.scrollY > 8);
  onScroll();
  window.addEventListener("scroll", onScroll, { passive: true });
  menuButton?.addEventListener("click", () => {
    const open = nav.classList.toggle("open");
    menuButton.setAttribute("aria-expanded", String(open));
  });
  nav?.querySelectorAll(".mobile-menu a").forEach(a => a.addEventListener("click", () => {
    nav.classList.remove("open");
    menuButton?.setAttribute("aria-expanded", "false");
  }));

  // Reveal
  const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const reveals = document.querySelectorAll(".reveal");
  if (reduced) {
    reveals.forEach(el => el.classList.add("in"));
  } else if ("IntersectionObserver" in window) {
    const observer = new IntersectionObserver(entries => {
      for (const entry of entries) {
        if (entry.isIntersecting) {
          entry.target.classList.add("in");
          observer.unobserve(entry.target);
        }
      }
    }, { threshold: 0.12, rootMargin: "0px 0px -40px" });
    reveals.forEach(el => observer.observe(el));
  } else {
    reveals.forEach(el => el.classList.add("in"));
  }

  // Runaway simulator
  const sim = document.querySelector("[data-sim]");
  if (!sim) return;
  const canvas = sim.querySelector("canvas");
  const statusEl = sim.querySelector("[data-sim-status]");
  const memEl = sim.querySelector("[data-sim-mem]");
  const riskEl = sim.querySelector("[data-sim-risk]");
  const barEl = sim.querySelector("[data-sim-bar]");
  const noteEl = sim.querySelector("[data-sim-note]");
  const toggleEl = sim.querySelector("[data-sim-toggle]");
  const stopEl = sim.querySelector("[data-sim-stop]");
  const toastEl = sim.querySelector("[data-sim-toast]");
  const ctx = canvas.getContext("2d");

  const MAX = 12.4;
  let mem = 1.2;
  let history = [];
  let paused = false;
  let stopped = false;
  let running = true;
  let visible = false;
  let touched = false;
  let lastTime = 0;
  let raf = 0;
  let dpr = Math.min(2, window.devicePixelRatio || 1);

  const css = () => getComputedStyle(root);
  function color(name) { return css().getPropertyValue(name).trim(); }

  function resize() {
    const rect = canvas.getBoundingClientRect();
    canvas.width = Math.max(1, Math.floor(rect.width * dpr));
    canvas.height = Math.max(1, Math.floor(rect.height * dpr));
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    draw();
  }

  function statusFor() {
    if (stopped) return ["STOPPED", "paused"];
    if (paused) return ["PAUSED", "paused"];
    if (mem >= 11) return ["RUNAWAY", "runaway"];
    if (mem >= 8) return ["WATCH", "watch"];
    return ["NORMAL", "normal"];
  }

  function updateUI() {
    const [label, cls] = statusFor();
    statusEl.textContent = label;
    statusEl.className = `status ${cls}`;
    memEl.textContent = `${mem.toFixed(1)} GB`;
    const risk = Math.round(Math.min(100, Math.max(0, ((mem - 2) / 10) * 100)));
    riskEl.textContent = `${risk}`;
    barEl.style.width = `${risk}%`;
    barEl.style.background = cls === "runaway" ? color("--red") : cls === "watch" ? color("--amber") : cls === "paused" ? color("--violet") : color("--green");
    if (stopped) {
      noteEl.textContent = "Freed 12.4 GB. Start a new session.";
      toggleEl.textContent = "Start again";
      toggleEl.classList.remove("danger");
      stopEl.disabled = true;
    } else if (paused) {
      noteEl.textContent = `Held at ${mem.toFixed(1)} GB. Resume or stop.`;
      toggleEl.textContent = "Resume";
      stopEl.disabled = false;
    } else {
      noteEl.textContent = mem >= 11
        ? "Over budget · growing 620 MB/min · 3 children"
        : mem >= 8
          ? "Approaching the 8 GB budget"
          : "Claude · storefront · within budget";
      toggleEl.textContent = "Pause";
      stopEl.disabled = false;
    }
  }

  function draw() {
    if (!canvas.width) return;
    const w = canvas.clientWidth;
    const h = canvas.clientHeight;
    ctx.clearRect(0, 0, w, h);
    const pad = { l: 12, r: 12, t: 14, b: 14 };
    const plotW = w - pad.l - pad.r;
    const plotH = h - pad.t - pad.b;

    // grid
    ctx.strokeStyle = color("--line");
    ctx.lineWidth = 1;
    for (let i = 0; i <= 3; i++) {
      const y = pad.t + (plotH * i) / 3;
      ctx.beginPath(); ctx.moveTo(pad.l, y); ctx.lineTo(w - pad.r, y); ctx.stroke();
    }
    // budget
    const budgetY = pad.t + plotH * (1 - 8 / 14);
    ctx.setLineDash([4, 4]);
    ctx.strokeStyle = color("--amber");
    ctx.globalAlpha = 0.65;
    ctx.beginPath(); ctx.moveTo(pad.l, budgetY); ctx.lineTo(w - pad.r, budgetY); ctx.stroke();
    ctx.globalAlpha = 1;
    ctx.setLineDash([]);
    ctx.fillStyle = color("--amber");
    ctx.font = "9px -apple-system, BlinkMacSystemFont, sans-serif";
    ctx.textAlign = "right";
    ctx.fillText("8 GB budget", w - pad.r - 2, budgetY - 5);

    if (history.length < 2) return;
    const x = i => pad.l + plotW * (i / Math.max(1, history.length - 1));
    const y = v => pad.t + plotH * (1 - Math.min(1, v / 14));

    ctx.beginPath();
    ctx.moveTo(x(0), y(history[0]));
    for (let i = 1; i < history.length; i++) ctx.lineTo(x(i), y(history[i]));
    ctx.lineTo(x(history.length - 1), h - pad.b);
    ctx.lineTo(x(0), h - pad.b);
    ctx.closePath();
    const gradient = ctx.createLinearGradient(0, pad.t, 0, h - pad.b);
    gradient.addColorStop(0, color("--red") + "38");
    gradient.addColorStop(1, color("--red") + "00");
    ctx.fillStyle = gradient;
    ctx.fill();

    ctx.beginPath();
    ctx.moveTo(x(0), y(history[0]));
    for (let i = 1; i < history.length; i++) ctx.lineTo(x(i), y(history[i]));
    ctx.strokeStyle = stopped ? color("--green") : paused ? color("--violet") : mem >= 8 ? color("--red") : color("--blue");
    ctx.lineWidth = 2;
    ctx.lineJoin = "round";
    ctx.lineCap = "round";
    ctx.stroke();

    const lastX = x(history.length - 1);
    const lastY = y(history[history.length - 1]);
    ctx.beginPath(); ctx.arc(lastX, lastY, 3.5, 0, Math.PI * 2);
    ctx.fillStyle = paused ? color("--violet") : mem >= 8 ? color("--red") : color("--blue");
    ctx.fill();
    ctx.beginPath(); ctx.arc(lastX, lastY, 1.5, 0, Math.PI * 2);
    ctx.fillStyle = color("--surface");
    ctx.fill();
  }

  function tick(time) {
    raf = 0;
    if (!visible) return;
    if (!lastTime) lastTime = time;
    const dt = Math.min(0.06, (time - lastTime) / 1000);
    lastTime = time;

    if (running && !paused && !stopped) {
      mem = Math.min(MAX, mem + dt * (0.56 + mem * 0.018));
      history.push(mem);
      if (history.length > 120) history.shift();
    }
    updateUI();
    draw();
    raf = requestAnimationFrame(tick);
  }

  function start() {
    if (raf || reduced) return;
    lastTime = 0;
    raf = requestAnimationFrame(tick);
  }
  function stop() {
    if (raf) cancelAnimationFrame(raf);
    raf = 0;
  }

  toggleEl.addEventListener("click", () => {
    touched = true;
    if (stopped) {
      mem = 1.2;
      history = [];
      stopped = false;
      paused = false;
      running = true;
      start();
    } else if (paused) {
      paused = false;
      running = true;
      start();
    } else {
      paused = true;
      running = false;
    }
    updateUI();
    draw();
  });

  stopEl.addEventListener("click", () => {
    touched = true;
    stopped = true;
    paused = false;
    running = false;
    mem = 1.2;
    history = [];
    updateUI();
    draw();
    toastEl.textContent = "Freed 12.4 GB · session stopped";
    toastEl.classList.add("show");
    setTimeout(() => toastEl.classList.remove("show"), 2600);
  });

  // Initial state
  if (reduced) {
    mem = 12.4;
    history = Array.from({ length: 60 }, (_, i) => 1.2 + (11.2 * i) / 59);
    running = false;
    paused = false;
  } else {
    history = [1.2, 1.2];
  }
  updateUI();
  resize();
  window.addEventListener("resize", resize, { passive: true });

  if ("IntersectionObserver" in window) {
    const io = new IntersectionObserver(entries => {
      for (const entry of entries) {
        visible = entry.isIntersecting;
        if (visible) start(); else stop();
      }
    }, { threshold: 0.2 });
    io.observe(sim);
  } else {
    visible = true;
    start();
  }
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) stop();
    else if (visible) start();
  });
})();
