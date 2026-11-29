export type Comparison = {
  slug: string;
  name: string;
  title: string;
  desc: string;
  intro: string;
  verdict: string;
  rows: string[][];
  wins: string[];
  theirs: string[];
  chooseUs: string[];
  chooseThem: string[];
};

export const comparisons: Comparison[] = [
  {
    slug: "vitals",
    name: "Vitals",
    title: "Loadhold vs Vitals",
    desc: "Vitals is a mature app-grouped monitor with history, fans, per-app volume and MCP. Loadhold is a local agent guard with budgets, project cost and safe stop.",
    intro: "Vitals is the closest comparison, and the app that started this study. It is a mature, signed, paid monitor that groups helpers under apps and remembers what happened. Loadhold is a smaller beta with a sharper job: guard the agent sessions that now dominate a developer's Mac.",
    verdict: "",
    rows: [
      ["Price", "$29–49 one-time depending on tier; varies by launch/store", "Free for the first 100"],
      ["Source", "Closed", "GPLv3 open source"],
      ["Maturity", "Signed, notarized, shipping updates", "Beta; ad-hoc signed; notarization next"],
      ["macOS", "macOS 15+", "macOS 26+ (on-device assistant)"],
      ["App grouping", "Strong; one row per app, helpers folded in", "Strong; app + project + agent session"],
      ["Agent guard", "Sessions and AI plan limits", "Risk score, budgets, Pause/Stop/Force with preview"],
      ["Reversible hold", "No", "SIGSTOP/SIGCONT on the whole session tree"],
      ["Session receipt", "No", "Local PNG + JSON; no account"],
      ["Project ledger", "Ports, memory, dev servers", "CPU, memory, disk, energy, estimated cost, idle time"],
      ["Token control", "AI plan limits; no per-session budgets", "Per-session tokens, $, burn rate, cache hit and budget pause"],
      ["History", "30 days to a year depending on build/page", "30k raw points (~16h) + event replay"],
      ["Safe stop", "Quit an app/project; asks first", "Dependency preview, SIGSTOP/SIGTERM/SIGKILL"],
      ["AI", "MCP server for Claude/Codex/Cursor; external assistant", "On-device Apple Intelligence + local rules fallback"],
      ["Fan control", "Yes", "Read-only"],
      ["Per-app volume", "Yes", "No"],
      ["Menu bar", "Configurable modules", "Score or any metric"],
      ["Weather/clock", "Yes", "No"],
      ["Localization", "14 languages", "English"],
      ["AI plan limits", "Yes, across accounts", "Local estimates; no vendor API"],
      ["CLI", "Full `vitals` command with JSON/CSV", "`--json`, `--guard`, `--ask` only"],
      ["Privacy", "Local monitoring; license/update checks", "No network client in this build"]
    ],
    wins: [
      "Reversible hold on the whole session",
      "A local session receipt you can share",
      "Scores the whole agent process tree, not one process",
      "Per-session budgets for memory, CPU-minutes and runtime",
      "Reversible Pause, graceful Stop and Force with a dependency preview",
      "Project energy, estimated electricity cost and idle time",
      "On-device assistant over local telemetry, no account",
      "Event-level replay tied to actions"
    ],
    theirs: [
      "Notarized, mature distribution and update pipeline",
      "Fan control and a per-app volume mixer",
      "MCP server and a full terminal `vitals` command",
      "AI plan limits across accounts",
      "A year of history and 14-language localization",
      "macOS 15 and Intel support"
    ],
    chooseUs: ["You run Claude Code/Codex/OpenCode daily.", "You have been burned by swap or a 30 GB session.", "You want project cost and safe stop more than fan curves."],
    chooseThem: ["You want a finished, signed app today.", "You need fan control or per-app volume.", "You need MCP/CLI integration or macOS 15."]
  },
  {
    slug: "istat-menus",
    name: "iStat Menus",
    title: "Loadhold vs iStat Menus",
    desc: "iStat Menus owns sensors, fan control and menu-bar depth. Loadhold owns agent guarding, project cost and safe action.",
    intro: "iStat Menus is the category benchmark: every sensor, fan control, weather, clocks and a decade of polish. It is a menu-bar monitor. Loadhold is a window-first guard for agent-heavy work.",
    verdict: "Keep iStat Menus if you want every sensor and fan curve. Add Loadhold if your Mac is now running agents and you need to know which session is eating it and what is safe to stop.",
    rows: [
      ["Price", "$11.99 one-time (family $14.99)", "Free for the first 100"],
      ["Primary shape", "Menu bar + dropdowns", "Window + menu bar score"],
      ["Sensors", "Deepest coverage; every probe it can read", "CPU, GPU, SSD, battery, fans (read-only)"],
      ["Fan control", "Yes", "No"],
      ["Process manager", "No full window/process list", "App/project/session tree + inspector"],
      ["Agent guard", "No", "Yes: risk, budgets, pause/stop"],
      ["Reversible hold", "No", "SIGSTOP/SIGCONT on the whole session tree"],
      ["Session receipt", "No", "Local PNG + JSON; no account"],
      ["Project cost", "No", "Energy, token cost, estimated cost, idle time"],
      ["Token control", "No", "Per-session tokens, $, burn rate and budget pause"],
      ["History", "Dropdown graphs; length not stated", "Event replay + 30k raw points"],
      ["Weather/clock", "Yes", "No"],
      ["On-device assistant", "No", "Yes"],
      ["Maturity", "Very mature, signed", "Beta, ad-hoc signed"]
    ],
    wins: ["Reversible hold on the whole session", "A local session receipt you can share", "Agent tree + runaway score", "Safe-stop previews", "Project cost ledger", "On-device explanations", "Event replay"],
    theirs: ["Sensor breadth and fan control", "Weather and clocks", "Menu-bar customization", "Maturity and price", "macOS 11–15 support"],
    chooseUs: ["The question is “why is my agent session hurting my Mac?”", "You want a full diagnosis and a safe action."],
    chooseThem: ["You want the most sensors in the least space.", "You need fan control or weather."]
  },
  {
    slug: "stats",
    name: "Stats",
    title: "Loadhold vs Stats",
    desc: "Stats is the best free open-source menu-bar monitor. Loadhold is a free-launch agent guard with diagnosis and safe action.",
    intro: "Stats is the free, open-source default for menu-bar metrics: CPU, GPU, memory, disk, network, battery, sensors, Bluetooth. It is excellent at showing numbers. Loadhold is trying to answer a different question and act on it.",
    verdict: "If you want free menu-bar graphs, use Stats and keep it. If you want to know why a coding agent is hurting the Mac and what is safe to stop, Loadhold is the different tool.",
    rows: [
      ["Price", "Free, MIT", "Free for the first 100"],
      ["Source", "Open source, community-maintained", "GPLv3 open source"],
      ["Menu bar", "Strong module system", "Score/CPU/memory/network/battery/temp"],
      ["Sensors", "Yes, including temperature/voltage/power", "Temperatures + fans; no voltage/power rails"],
      ["Process manager", "Process list", "App/project/agent tree + inspector"],
      ["Agent guard", "No", "Yes"],
      ["Reversible hold", "No", "SIGSTOP/SIGCONT on the whole session tree"],
      ["Session receipt", "No", "Local PNG + JSON; no account"],
      ["Project cost", "No", "Yes"],
      ["Token control", "No", "Per-session tokens, $, burn rate and budget pause"],
      ["History", "Partial", "Event replay + raw history"],
      ["Safe stop", "No", "Dependency preview + pause/stop"],
      ["Assistant", "No", "On-device"],
      ["Support", "Community", "Independent beta support"]
    ],
    wins: ["Reversible hold on the whole session", "A local session receipt you can share", "Agent-specific diagnosis", "Project cost and idle detection", "Safe actions with preview", "On-device assistant", "A curated default experience"],
    theirs: ["Free and open source", "Sensor breadth", "Community and translations", "Menu-bar customization", "Maturity"],
    chooseUs: ["You run agents and want a guard, not a graph.", "You value a safe stop over a hundred toggles."],
    chooseThem: ["You want free/open source.", "You want maximum sensor and menu-bar configurability."]
  },
  {
    slug: "activity-monitor",
    name: "Activity Monitor",
    title: "Loadhold vs Activity Monitor",
    desc: "Activity Monitor is the built-in process truth. Loadhold adds app/agent grouping, diagnosis, replay and safe action.",
    intro: "Activity Monitor is already on every Mac and is the right place to sample a process, take a spindump or see every PID. Loadhold does not replace its process truth; it replaces the hunt.",
    verdict: "Keep Activity Monitor for a one-off forensic look. Use Loadhold for the daily question: which app, project or agent is responsible, what changed, and what can I safely stop?",
    rows: [
      ["Price", "Included with macOS", "Free for the first 100"],
      ["Process list", "Every process, every user", "App/project/session grouping + inspector"],
      ["Menu bar", "No (Dock graph only)", "Score or any metric"],
      ["History", "Live graphs, minimal", "Event replay + raw history"],
      ["Diagnosis", "You read the columns", "Score + evidence + action"],
      ["Agent guard", "No", "Yes"],
      ["Reversible hold", "No", "SIGSTOP/SIGCONT on the whole session tree"],
      ["Session receipt", "No", "Local PNG + JSON; no account"],
      ["Safe stop", "Quit/force quit a process", "Dependency preview + pause/stop"],
      ["Token control", "No", "Per-session tokens, $, burn rate and budget pause"],
      ["Sample/spindump", "Yes", "No"],
      ["Assistant", "No", "On-device"]
    ],
    wins: ["Reversible hold on the whole session", "A local session receipt you can share", "One row per app, project or agent", "Explains the cause", "Replay what changed", "Guards runaway sessions", "Safe action"],
    theirs: ["Free and built in", "Complete system/process truth", "Sample and spindump", "No install or permission friction"],
    chooseUs: ["Activity Monitor leaves you adding up helpers.", "You need an answer and an action."],
    chooseThem: ["You need a one-off system forensic tool.", "You do not want another app installed."]
  },
  {
    slug: "macstats-lume",
    name: "MacStats & Lume",
    title: "Loadhold vs MacStats & Lume",
    desc: "MacStats and Lume sell plain-English explanations and a health score. Loadhold goes agent-aware and adds safe action and project cost.",
    intro: "MacStats Pro ($14.99) sells plain-English AI explanations and anomaly detection. Lume (free, $9.99 Pro) sells a daily health score, sleep report and network diagnosis. Both prove buyers want answers, not more numbers. Loadhold's answer is narrower and more actionable: the agent era.",
    verdict: "If you want a lightweight daily health score with sleep and network detail, Lume or MacStats may be enough. If the thing hurting your Mac is a coding agent and its dev stack, Loadhold is built for that.",
    rows: [
      ["Price", "MacStats free/$14.99 Pro; Lume free/$9.99 Pro", "Free for the first 100"],
      ["Explanation", "MacStats Pro, AI explanations (sends process name/coarse metrics)", "On-device, local telemetry"],
      ["Health score", "MacStats anomaly detection; Lume daily score by category", "Loadhold score with evidence and named cause"],
      ["Agent guard", "No", "Yes"],
      ["Reversible hold", "No", "SIGSTOP/SIGCONT on the whole session tree"],
      ["Session receipt", "No", "Local PNG + JSON; no account"],
      ["Project cost", "No", "Energy, token cost, estimated cost, idle"],
      ["Token control", "No", "Per-session tokens, $, burn rate and budget pause"],
      ["Replay", "MacStats incident history; Lume trends", "Event-level replay + actions"],
      ["Sleep/network diagnosis", "Lume: yes", "No (planned)"],
      ["Safe stop", "No", "Dependency preview + pause/stop"],
      ["Temperature", "MacStats thermal state; Lume no sensors", "SMC temperature + fan RPM (read-only)"]
    ],
    wins: ["Reversible hold on the whole session", "A local session receipt you can share", "Names the agent and the project", "Budgets and safe action", "Energy/cost per project", "On-device assistant", "Replay of actions and events"],
    theirs: ["Lume's sleep and hop-by-hop network diagnosis", "MacStats' simple anomaly explanations", "Established pricing", "Polished daily-score experience", "Mac App Store distribution"],
    chooseUs: ["Your pain is an agent session, not a mystery score.", "You want to act, not just read a score."],
    chooseThem: ["You want sleep/battery/network depth.", "You want a $9.99–$14.99 finished app today."]
  }
];
