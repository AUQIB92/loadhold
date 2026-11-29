"use client";

import { useEffect, useRef, useState } from "react";

const MAX = 14;
const BUDGET = 8;
const START = 1.2;
const SEED = [1.2, 1.5, 1.9, 2.4, 2.9, 3.4, 4.0, 4.6, 5.1, 5.6, 6.0, 6.4];

type Status = "normal" | "watch" | "runaway" | "paused";

const statusLabel: Record<Status, string> = {
  normal: "NORMAL",
  watch: "WATCH",
  runaway: "RUNAWAY",
  paused: "PAUSED",
};

export default function Simulator() {
  const [memory, setMemory] = useState(6.4);
  const [history, setHistory] = useState<number[]>(SEED);
  const [running, setRunning] = useState(true);
  const [paused, setPaused] = useState(false);
  const [lastFreed, setLastFreed] = useState<number | null>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);

  const risk = Math.max(0, Math.min(100, Math.round(((memory - START) / 11.2) * 78)));
  const status: Status = paused
    ? "paused"
    : !running
      ? "normal"
      : memory > 10.5
        ? "runaway"
        : memory > BUDGET
          ? "watch"
          : "normal";

  const note = paused
    ? "held with SIGSTOP · reversible"
    : !running
      ? lastFreed
        ? `${lastFreed.toFixed(1)} GB freed · session stopped`
        : "Claude · storefront · within budget"
      : memory > BUDGET
        ? "over the 8 GB budget · pause is reversible"
        : "Claude · storefront · within budget";

  useEffect(() => {
    if (!running || paused) return;
    const id = window.setInterval(() => {
      setMemory((previous) => {
        const next = Math.min(MAX, previous + 0.16 + Math.random() * 0.13);
        setHistory((points) => [...points.slice(-59), next]);
        return next;
      });
    }, 320);
    return () => window.clearInterval(id);
  }, [running, paused]);

  useEffect(() => {
    if (!running) return;
    if (memory >= MAX) setRunning(false);
  }, [memory, running]);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;

    const draw = () => {
      const parent = canvas.parentElement;
      if (!parent) return;
      const ratio = Math.min(2, window.devicePixelRatio || 1);
      const width = parent.clientWidth;
      const height = parent.clientHeight;
      if (!width || !height) return;
      canvas.width = Math.round(width * ratio);
      canvas.height = Math.round(height * ratio);
      canvas.style.width = `${width}px`;
      canvas.style.height = `${height}px`;
      const ctx = canvas.getContext("2d");
      if (!ctx) return;
      ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
      ctx.clearRect(0, 0, width, height);

      ctx.strokeStyle = "rgba(18, 17, 14, 0.08)";
      ctx.lineWidth = 1;
      for (let i = 1; i < 4; i++) {
        const y = (height / 4) * i + 0.5;
        ctx.beginPath();
        ctx.moveTo(0, y);
        ctx.lineTo(width, y);
        ctx.stroke();
      }

      const points = history.length === 1 ? [history[0], history[0]] : history;
      const x = (index: number) => (index / (points.length - 1)) * width;
      const y = (value: number) => height - (value / MAX) * height;

      const area = ctx.createLinearGradient(0, 0, 0, height);
      area.addColorStop(0, "rgba(194, 65, 12, 0.13)");
      area.addColorStop(1, "rgba(194, 65, 12, 0.01)");
      ctx.beginPath();
      ctx.moveTo(x(0), y(points[0]));
      points.forEach((value, index) => ctx.lineTo(x(index), y(value)));
      ctx.lineTo(width, height);
      ctx.lineTo(0, height);
      ctx.closePath();
      ctx.fillStyle = area;
      ctx.fill();

      ctx.beginPath();
      points.forEach((value, index) => {
        if (index === 0) ctx.moveTo(x(index), y(value));
        else ctx.lineTo(x(index), y(value));
      });
      ctx.strokeStyle = "#c2410c";
      ctx.lineWidth = 1.6;
      ctx.lineJoin = "round";
      ctx.lineCap = "round";
      ctx.stroke();

      const lastX = width;
      const lastY = y(points[points.length - 1]);
      ctx.beginPath();
      ctx.arc(lastX - 2, lastY, 3, 0, Math.PI * 2);
      ctx.fillStyle = "#c2410c";
      ctx.fill();
      ctx.beginPath();
      ctx.arc(lastX - 2, lastY, 5.5, 0, Math.PI * 2);
      ctx.strokeStyle = "rgba(194, 65, 12, 0.22)";
      ctx.stroke();
    };

    draw();
    const observer = new ResizeObserver(draw);
    if (canvas.parentElement) observer.observe(canvas.parentElement);
    return () => observer.disconnect();
  }, [history, memory]);

  const primary = () => {
    if (!running) {
      setMemory(START);
      setHistory([START]);
      setLastFreed(null);
      setPaused(false);
      setRunning(true);
      return;
    }
    setPaused((value) => !value);
  };

  const stop = () => {
    const freed = memory;
    setRunning(false);
    setPaused(false);
    setLastFreed(freed);
    setMemory(0.9);
    setHistory((points) => [...points.slice(-59), 0.9]);
  };

  return (
    <div className="console" aria-label="Simulated Loadhold agent watchdog">
      <div className="console-bar">
        <span>
          <strong>Agent Watch</strong> · simulated
        </span>
        <span className={`status-chip ${status}`} aria-live="polite">
          {statusLabel[status]}
        </span>
      </div>
      <div className="console-chart">
        <canvas ref={canvasRef} aria-label="Session memory over time" />
        <div className="budget-line">
          <span>8 GB budget</span>
        </div>
      </div>
      <div className="console-metrics">
        <div className="console-metric">
          <span>Session memory</span>
          <b>{memory.toFixed(1)} GB</b>
        </div>
        <div className="console-metric">
          <span>Risk</span>
          <b>
            {risk}
            <small style={{ fontSize: 9, color: "var(--ink-3)" }}>/100</small>
          </b>
        </div>
        <div className="console-metric">
          <span>Budget</span>
          <b>8 GB</b>
        </div>
      </div>
      <div className="console-foot">
        <span className="console-note">{note}</span>
        <div className="console-actions">
          <button className="sim-btn primary" type="button" onClick={primary}>
            {!running ? "Start session" : paused ? "Resume" : "Pause"}
          </button>
          <button
            className="sim-btn danger"
            type="button"
            onClick={stop}
            disabled={!running && memory < 1}
          >
            Stop
          </button>
        </div>
      </div>
    </div>
  );
}
