// Loadhold's token-ledger scanner.
//
// Claude Code and Codex keep their own JSONL logs. They can grow to hundreds of
// megabytes, and parsing them is the heaviest repeated job in the app. This
// helper streams today's files and prints a small JSON ledger: one row per
// session, with the four token classes, the models used, and any cost the CLI
// recorded itself. The Swift app falls back to its own parser when absent.

use serde_json::{json, Map, Value};
use std::collections::{BTreeMap, HashSet};
use std::env;
use std::fs::File;
use std::io::{BufRead, BufReader};
use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const MAX_FILES: usize = 120;
const MAX_BYTES: u64 = 220 * 1024 * 1024;
const MAX_POINTS: usize = 20_000;
const MAX_AGE_SECS: u64 = 36 * 3600;

#[derive(Default, Clone)]
struct Tokens {
    input: u64,
    output: u64,
    cache_read: u64,
    cache_write: u64,
    turns: u64,
    tool_calls: u64,
}

impl Tokens {
    fn add(&mut self, other: &Tokens) {
        self.input += other.input;
        self.output += other.output;
        self.cache_read += other.cache_read;
        self.cache_write += other.cache_write;
        self.turns += other.turns;
        self.tool_calls += other.tool_calls;
    }

    fn total(&self) -> u64 {
        self.input + self.output + self.cache_read + self.cache_write
    }
}

struct ModelAcc {
    tokens: Tokens,
    cost: f64,
    cost_known: bool,
}

struct Acc {
    id: String,
    agent: &'static str,
    cwd: Option<String>,
    branch: Option<String>,
    started: i64,
    updated: i64,
    tokens: Tokens,
    total_cost: f64,
    cost_known: bool,
    models: BTreeMap<String, ModelAcc>,
}

impl Acc {
    fn new(id: String, agent: &'static str) -> Self {
        Acc {
            id,
            agent,
            cwd: None,
            branch: None,
            started: 0,
            updated: 0,
            tokens: Tokens::default(),
            total_cost: 0.0,
            cost_known: false,
            models: BTreeMap::new(),
        }
    }

    fn touch(&mut self, ms: i64) {
        if ms > 0 {
            if self.started == 0 || ms < self.started {
                self.started = ms;
            }
            self.updated = self.updated.max(ms);
        }
    }

    fn add_model(&mut self, name: &str, delta: &Tokens, cost: Option<f64>) {
        let entry = self
            .models
            .entry(name.to_string())
            .or_insert_with(|| ModelAcc {
                tokens: Tokens::default(),
                cost: 0.0,
                cost_known: false,
            });
        entry.tokens.add(delta);
        if let Some(value) = cost {
            entry.cost += value;
            entry.cost_known = true;
        }
    }
}

fn main() {
    let args = Args::parse();
    let start = SystemTime::now();
    let home = env::var("HOME").unwrap_or_else(|_| ".".into());

    let claude_root = Path::new(&home).join(".claude/projects");
    let codex_root = Path::new(&home).join(".codex/sessions");

    let mut files: Vec<(PathBuf, &'static str)> = Vec::new();
    collect(&claude_root, &args, "claude", &mut files);
    collect(&codex_root, &args, "codex", &mut files);
    files.sort_by(|a, b| a.0.cmp(&b.0));
    files.truncate(MAX_FILES);

    let mut sessions: BTreeMap<String, Acc> = BTreeMap::new();
    let mut points: Vec<Value> = Vec::new();
    let mut bytes = 0u64;

    for (path, agent) in &files {
        if bytes > MAX_BYTES {
            break;
        }
        let size = std::fs::metadata(path).map(|m| m.len()).unwrap_or(0);
        if size == 0 || size > MAX_BYTES {
            continue;
        }
        bytes += size;
        scan_file(path, agent, &args, &mut sessions, &mut points);
    }

    points.sort_by_key(|p| p.get("t").and_then(Value::as_i64).unwrap_or(0));
    if points.len() > MAX_POINTS {
        points.drain(0..points.len() - MAX_POINTS);
    }

    let elapsed = start.elapsed().unwrap_or(Duration::ZERO).as_millis();
    println!("{}", render(&sessions, &points, &args, files.len(), bytes, elapsed));
}

// MARK: - Arguments

struct Args {
    since_secs: u64,
    since_iso: String,
}

impl Args {
    fn parse() -> Self {
        let args: Vec<String> = env::args().collect();
        let mut since_secs = 0u64;
        let mut since_iso = String::new();
        let mut i = 1;
        while i < args.len() {
            match args[i].as_str() {
                "--since" if i + 1 < args.len() => {
                    since_secs = args[i + 1].parse().unwrap_or(0);
                    i += 2;
                }
                "--since-iso" if i + 1 < args.len() => {
                    since_iso = args[i + 1].clone();
                    i += 2;
                }
                _ => i += 1,
            }
        }
        if since_iso.is_empty() && since_secs > 0 {
            since_iso = iso_prefix(since_secs);
        }
        Args {
            since_secs,
            since_iso,
        }
    }

    fn keep(&self, timestamp: Option<&str>) -> bool {
        if self.since_iso.is_empty() {
            return true;
        }
        match timestamp {
            Some(value) if value.len() >= 19 => value >= self.since_iso.as_str(),
            _ => true,
        }
    }
}

fn iso_prefix(epoch: u64) -> String {
    let days = (epoch / 86_400) as i64;
    let secs = (epoch % 86_400) as i64;
    let (y, m, d) = civil_from_days(days);
    format!(
        "{:04}-{:02}-{:02}T{:02}:{:02}:{:02}",
        y,
        m,
        d,
        secs / 3600,
        (secs % 3600) / 60,
        secs % 60
    )
}

// MARK: - File discovery

fn collect(root: &Path, args: &Args, agent: &'static str, out: &mut Vec<(PathBuf, &'static str)>) {
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    walk(root, args, agent, now, out);
}

fn walk(
    dir: &Path,
    args: &Args,
    agent: &'static str,
    now: u64,
    out: &mut Vec<(PathBuf, &'static str)>,
) {
    if out.len() >= MAX_FILES {
        return;
    }
    let Ok(entries) = std::fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        if out.len() >= MAX_FILES {
            return;
        }
        let path = entry.path();
        if path.is_dir() {
            walk(&path, args, agent, now, out);
            continue;
        }
        if path.extension().and_then(|e| e.to_str()) != Some("jsonl") {
            continue;
        }
        let Ok(meta) = entry.metadata() else {
            continue;
        };
        if meta.len() == 0 || meta.len() > MAX_BYTES {
            continue;
        }
        let modified = meta
            .modified()
            .ok()
            .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
            .map(|d| d.as_secs())
            .unwrap_or(0);
        let floor = args.since_secs.max(now.saturating_sub(MAX_AGE_SECS));
        if modified + 60 >= floor {
            out.push((path, agent));
        }
    }
}

// MARK: - Scanning

fn scan_file(
    path: &Path,
    agent: &str,
    args: &Args,
    sessions: &mut BTreeMap<String, Acc>,
    points: &mut Vec<Value>,
) {
    let Ok(file) = File::open(path) else {
        return;
    };
    let stem = path
        .file_stem()
        .and_then(|s| s.to_str())
        .unwrap_or("session")
        .to_string();
    let reader = BufReader::with_capacity(256 * 1024, file);
    let mut seen = HashSet::new();
    let mut current: Option<String> = None;
    let mut codex_id = stem.clone();

    for line in reader.lines() {
        let Ok(line) = line else { continue };
        if line.len() < 2 {
            continue;
        }
        let Ok(value) = serde_json::from_str::<Value>(&line) else {
            continue;
        };
        match agent {
            "claude" => {
                claude_line(&value, &stem, args, sessions, &mut seen, &mut current, points);
            }
            "codex" => {
                codex_line(&value, &mut codex_id, args, sessions, &mut seen, points);
            }
            _ => {}
        }
    }
}

fn claude_line(
    value: &Value,
    stem: &str,
    args: &Args,
    sessions: &mut BTreeMap<String, Acc>,
    seen: &mut HashSet<String>,
    current: &mut Option<String>,
    points: &mut Vec<Value>,
) {
    let session_id = value
        .get("sessionId")
        .and_then(Value::as_str)
        .unwrap_or(stem)
        .to_string();
    let key = format!("claude:{}", session_id);
    current.get_or_insert_with(|| key.clone());

    let timestamp = value.get("timestamp").and_then(Value::as_str);
    let ms = timestamp.and_then(iso_to_ms).unwrap_or(0);
    let kind = value.get("type").and_then(Value::as_str).unwrap_or("");

    let entry = sessions
        .entry(key.clone())
        .or_insert_with(|| Acc::new(session_id.clone(), "claude"));
    entry.touch(ms);

    if let Some(cwd) = value.get("cwd").and_then(Value::as_str) {
        if entry.cwd.is_none() {
            entry.cwd = Some(cwd.to_string());
        }
    }
    if let Some(branch) = value.get("gitBranch").and_then(Value::as_str) {
        if entry.branch.is_none() {
            entry.branch = Some(branch.to_string());
        }
    }

    match kind {
        "assistant" => {
            if !args.keep(timestamp) {
                return;
            }
            let Some(message) = value.get("message") else {
                return;
            };
            let model = message
                .get("model")
                .and_then(Value::as_str)
                .unwrap_or("unknown");
            if model == "<synthetic>" {
                return;
            }
            let Some(usage) = message.get("usage") else {
                return;
            };
            let request = value
                .get("requestId")
                .and_then(Value::as_str)
                .unwrap_or("");
            let message_id = message.get("id").and_then(Value::as_str).unwrap_or("");
            let stamp = value
                .get("uuid")
                .and_then(Value::as_str)
                .unwrap_or("");
            let dedup = if !request.is_empty() {
                format!("{}:{}", request, message_id)
            } else if !message_id.is_empty() {
                message_id.to_string()
            } else {
                stamp.to_string()
            };
            if !dedup.is_empty() && !seen.insert(dedup) {
                return;
            }

            let mut delta = Tokens::default();
            delta.input = num(usage, "input_tokens");
            delta.output = num(usage, "output_tokens");
            delta.cache_write = num(usage, "cache_creation_input_tokens");
            delta.cache_read = num(usage, "cache_read_input_tokens");
            delta.turns = 1;
            delta.tool_calls = message
                .get("content")
                .and_then(Value::as_array)
                .map(|items| {
                    items
                        .iter()
                        .filter(|item| {
                            item.get("type").and_then(Value::as_str) == Some("tool_use")
                        })
                        .count() as u64
                })
                .unwrap_or(0);

            let cost = value
                .get("costUSD")
                .and_then(Value::as_f64)
                .or_else(|| message.get("costUSD").and_then(Value::as_f64));

            entry.tokens.add(&delta);
            entry.add_model(model, &delta, cost);
            if let Some(cost) = cost {
                entry.total_cost += cost;
                entry.cost_known = true;
            }
            if ms > 0 && delta.total() > 0 {
                points.push(json!({
                    "t": ms,
                    "agent": "claude",
                    "session": session_id,
                    "model": model,
                    "input": delta.input,
                    "output": delta.output,
                    "cache_read": delta.cache_read,
                    "cache_write": delta.cache_write,
                    "cost_usd": cost,
                }));
            }
        }
        "cost-state" => {
            // Claude Code writes an authoritative cumulative total. Use it for
            // the session receipt, but keep daily totals from the per-turn
            // messages above so a resumed session does not bill yesterday.
            if let Some(total) = value.get("totalCostUSD").and_then(Value::as_f64) {
                entry.total_cost = total;
                entry.cost_known = true;
            }
            if let Some(start) = value.get("startTime").and_then(Value::as_i64) {
                entry.touch(start);
            }
            if let Some(usage) = value.get("modelUsage").and_then(Value::as_object) {
                for (model, raw) in usage {
                    let cost = raw.get("costUSD").and_then(Value::as_f64);
                    if let Some(model_entry) = entry.models.get_mut(model) {
                        if let Some(cost) = cost {
                            model_entry.cost = cost;
                            model_entry.cost_known = true;
                        }
                    } else {
                        // Registration only: never fold a cumulative model total
                        // into today's per-turn ledger.
                        entry.add_model(model, &Tokens::default(), cost);
                    }
                }
            }
        }
        _ => {}
    }
}

fn codex_line(
    value: &Value,
    current_id: &mut String,
    args: &Args,
    sessions: &mut BTreeMap<String, Acc>,
    seen: &mut HashSet<String>,
    points: &mut Vec<Value>,
) {
    let kind = value.get("type").and_then(Value::as_str).unwrap_or("");
    let payload = value.get("payload").unwrap_or(&Value::Null);
    let timestamp = value.get("timestamp").and_then(Value::as_str);
    let ms = timestamp.and_then(iso_to_ms).unwrap_or(0);

    if kind == "session_meta" {
        if let Some(id) = payload.get("id").and_then(Value::as_str) {
            *current_id = id.to_string();
        }
    }
    let session_id = current_id.clone();
    let key = format!("codex:{}", session_id);
    let entry = sessions
        .entry(key)
        .or_insert_with(|| Acc::new(session_id.clone(), "codex"));
    entry.touch(ms);

    if kind == "session_meta" {
        if let Some(cwd) = payload.get("cwd").and_then(Value::as_str) {
            entry.cwd = Some(cwd.to_string());
        }
    }

    if kind == "turn_context" {
        if let Some(model) = payload.get("model").and_then(Value::as_str) {
            entry.models.entry(model.to_string()).or_insert_with(|| ModelAcc {
                tokens: Tokens::default(),
                cost: 0.0,
                cost_known: false,
            });
        }
    }

    let event_type = payload.get("type").and_then(Value::as_str).unwrap_or("");
    if event_type != "token_count" || !args.keep(timestamp) {
        return;
    }
    let Some(info) = payload.get("info") else {
        return;
    };
    let Some(usage) = info.get("last_token_usage") else {
        return;
    };
    if usage.is_null() {
        return;
    }

    let total_input = num(usage, "input_tokens");
    let cached = num(usage, "cached_input_tokens");
    let mut delta = Tokens::default();
    delta.input = total_input.saturating_sub(cached);
    delta.cache_read = cached;
    delta.output = num(usage, "output_tokens");
    // Reasoning tokens are already included in output_tokens for Codex.
    delta.turns = 1;

    let dedup = value
        .get("timestamp")
        .and_then(Value::as_str)
        .map(|t| format!("{}:{}:{}", t, delta.input, delta.output))
        .unwrap_or_default();
    if !dedup.is_empty() && !seen.insert(dedup) {
        return;
    }

    let model = entry
        .models
        .keys()
        .next()
        .cloned()
        .unwrap_or_else(|| "codex".to_string());

    entry.tokens.add(&delta);
    entry.add_model(&model, &delta, None);
    if ms > 0 && delta.total() > 0 {
        points.push(json!({
            "t": ms,
            "agent": "codex",
            "session": session_id,
            "model": model,
            "input": delta.input,
            "output": delta.output,
            "cache_read": delta.cache_read,
            "cache_write": delta.cache_write,
            "cost_usd": Value::Null,
        }));
    }
}

// MARK: - Output

fn render(
    sessions: &BTreeMap<String, Acc>,
    points: &[Value],
    args: &Args,
    files: usize,
    bytes: u64,
    elapsed: u128,
) -> Value {
    let mut rows: Vec<Value> = Vec::new();
    let mut totals = Tokens::default();
    let mut total_cost = 0.0;
    let mut agents: BTreeMap<String, (Tokens, f64, u64)> = BTreeMap::new();

    let mut ordered: Vec<&Acc> = sessions.values().collect();
    ordered.sort_by(|a, b| b.updated.cmp(&a.updated));

    for acc in ordered {
        let mut models: Vec<Value> = Vec::new();
        for (name, model) in &acc.models {
            models.push(json!({
                "name": name,
                "input": model.tokens.input,
                "output": model.tokens.output,
                "cache_read": model.tokens.cache_read,
                "cache_write": model.tokens.cache_write,
                "cost_usd": if model.cost_known { json!(model.cost) } else { Value::Null },
            }));
        }

        rows.push(json!({
            "id": acc.id,
            "agent": acc.agent,
            "project": acc.cwd.as_deref().and_then(project_name),
            "cwd": acc.cwd,
            "branch": acc.branch,
            "started": acc.started,
            "updated": acc.updated,
            "input": acc.tokens.input,
            "output": acc.tokens.output,
            "cache_read": acc.tokens.cache_read,
            "cache_write": acc.tokens.cache_write,
            "tokens": acc.tokens.total(),
            "turns": acc.tokens.turns,
            "tool_calls": acc.tokens.tool_calls,
            "cost_usd": if acc.cost_known { json!(acc.total_cost) } else { Value::Null },
            "models": models,
        }));

        totals.add(&acc.tokens);
        total_cost += acc.total_cost;
        let bucket = agents
            .entry(acc.agent.to_string())
            .or_insert_with(|| (Tokens::default(), 0.0, 0));
        bucket.0.add(&acc.tokens);
        bucket.1 += acc.total_cost;
        bucket.2 += 1;
    }

    let mut agents_json = Map::new();
    for (name, (tokens, cost, count)) in &agents {
        agents_json.insert(
            name.clone(),
            json!({
                "sessions": count,
                "input": tokens.input,
                "output": tokens.output,
                "cache_read": tokens.cache_read,
                "cache_write": tokens.cache_write,
                "tokens": tokens.total(),
                "cost_usd": cost,
            }),
        );
    }

    json!({
        "generated": now_ms(),
        "since": args.since_secs,
        "since_iso": args.since_iso,
        "files": files,
        "bytes": bytes,
        "elapsed_ms": elapsed,
        "totals": {
            "input": totals.input,
            "output": totals.output,
            "cache_read": totals.cache_read,
            "cache_write": totals.cache_write,
            "tokens": totals.total(),
            "turns": totals.turns,
            "cost_usd": total_cost,
            "sessions": rows.len(),
        },
        "agents": agents_json,
        "sessions": rows,
        "points": points,
    })
}

// MARK: - Helpers

fn num(value: &Value, key: &str) -> u64 {
    value.get(key).and_then(Value::as_u64).unwrap_or(0)
}

fn project_name(path: &str) -> Option<String> {
    Path::new(path)
        .file_name()
        .and_then(|name| name.to_str())
        .filter(|name| !name.is_empty() && *name != "/")
        .map(|name| name.to_string())
}

fn now_ms() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0)
}

// ISO-8601 → epoch milliseconds. Handles the forms the CLIs write:
// 2026-11-26T02:41:05.069Z, with optional fractional seconds.
fn iso_to_ms(text: &str) -> Option<i64> {
    let bytes = text.as_bytes();
    if bytes.len() < 19 {
        return None;
    }
    let year: i64 = text.get(0..4)?.parse().ok()?;
    let month: i64 = text.get(5..7)?.parse().ok()?;
    let day: i64 = text.get(8..10)?.parse().ok()?;
    let hour: i64 = text.get(11..13)?.parse().ok()?;
    let minute: i64 = text.get(14..16)?.parse().ok()?;
    let second: i64 = text.get(17..19)?.parse().ok()?;
    let millis = if bytes.len() > 20 && bytes[19] == b'.' {
        text.get(20..23)
            .and_then(|v| v.parse::<i64>().ok())
            .unwrap_or(0)
    } else {
        0
    };
    let days = days_from_civil(year, month, day);
    Some(days * 86_400_000 + hour * 3_600_000 + minute * 60_000 + second * 1_000 + millis)
}

fn days_from_civil(year: i64, month: i64, day: i64) -> i64 {
    let y = if month <= 2 { year - 1 } else { year };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = y - era * 400;
    let mp = (month + 9) % 12;
    let doy = (153 * mp + 2) / 5 + day - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe - 719_468
}

#[allow(dead_code)]
fn civil_from_days(days: i64) -> (i64, i64, i64) {
    let z = days + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    (if m <= 2 { y + 1 } else { y }, m, d)
}
