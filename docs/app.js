// 1. Install strip tabs + click-to-copy (blood-lang.org style)
const INSTALL_COMMANDS = {
  win: "git clone https://github.com/velumix/crimson && cd crimson && powershell -ExecutionPolicy Bypass -File installer\\build-installer.ps1",
  winbin: "git clone https://github.com/velumix/crimson && cd crimson && blood build --release -o crimson.exe && .\\crimson.exe",
  unix: "git clone https://github.com/velumix/crimson && cd crimson && blood build --release -o crimson && ./crimson",
  codemode: "crimson codemode init && crimson mcp-serve   # 2-tool Blood Code Mode MCP server",
  crsh: "blood build crimson.sh.main --release -o crsh.exe && .\\crsh.exe install-shell",
};

const installText = document.getElementById("bs-install-text");
const installCmd = document.getElementById("bs-install-cmd");
const installCopy = document.getElementById("bs-install-copy");

document.querySelectorAll(".bs-install-tab").forEach((btn) => {
  btn.addEventListener("click", () => {
    const key = btn.getAttribute("data-install");
    document.querySelectorAll(".bs-install-tab").forEach((b) => b.removeAttribute("data-current"));
    btn.setAttribute("data-current", "");
    if (installText && INSTALL_COMMANDS[key]) {
      installText.textContent = INSTALL_COMMANDS[key];
    }
  });
});

async function copyInstallCmd() {
  if (!installText || !installCmd || !installCopy) return;
  try {
    await navigator.clipboard.writeText(installText.textContent || "");
    installCmd.setAttribute("data-copied", "");
    installCopy.textContent = "copied";
    setTimeout(() => {
      installCmd.removeAttribute("data-copied");
      installCopy.textContent = "copy";
    }, 1500);
  } catch {
    installCopy.textContent = "select";
  }
}

if (installCmd) {
  installCmd.addEventListener("click", copyInstallCmd);
  installCmd.addEventListener("keydown", (e) => {
    if (e.key === "Enter" || e.key === " ") {
      e.preventDefault();
      copyInstallCmd();
    }
  });
}

// 2. Interactive Native GPU Studio showcase tabs
document.querySelectorAll(".tui-tab").forEach((btn) => {
  btn.addEventListener("click", () => {
    const target = btn.getAttribute("data-tab");
    document.querySelectorAll(".tui-tab").forEach((b) => b.removeAttribute("data-current"));
    document.querySelectorAll(".tui-pane, .gui-shot-pane").forEach((p) => p.classList.remove("is-active"));
    btn.setAttribute("data-current", "");
    const pane = document.getElementById(`pane-${target}`);
    if (pane) pane.classList.add("is-active");
  });
});

// 3. Interactive BUILD / PLAN capability gate (blood-lang.org #effects style)
const modeSummary = document.getElementById("mode-summary");
document.querySelectorAll(".mode-tab").forEach((btn) => {
  btn.addEventListener("click", () => {
    const mode = btn.getAttribute("data-mode");
    document.querySelectorAll(".mode-tab").forEach((b) => b.removeAttribute("data-current"));
    btn.setAttribute("data-current", "");
    const isPlan = mode === "plan";
    const rows = document.querySelectorAll("#tools-gate-list .bs-cap-row");
    let total = 0;
    let blocked = 0;
    rows.forEach((row) => {
      total += 1;
      const mutating = row.getAttribute("data-mutating") === "true";
      const badge = row.querySelector(".bs-cap-ok");
      if (isPlan && mutating) {
        blocked += 1;
        row.classList.add("bs-cap-denied");
        if (badge) badge.textContent = "blocked in PLAN";
      } else {
        row.classList.remove("bs-cap-denied");
        if (badge) badge.textContent = mutating ? "allowed (ASK gated)" : "allowed";
      }
    });
    if (modeSummary) {
      modeSummary.textContent = isPlan
        ? `${total - blocked} / ${total} read-only capabilities permitted · ${blocked} blocked`
        : `${total} / ${total} capabilities permitted`;
    }
  });
});

// 4. Live filter for keybindings & slash commands
const filterInput = document.getElementById("cmd-filter");
if (filterInput) {
  filterInput.addEventListener("input", () => {
    const q = filterInput.value.trim().toLowerCase();
    document.querySelectorAll(".filter-list .bs-cap-row").forEach((row) => {
      const txt = (row.textContent || "").toLowerCase();
      row.style.display = !q || txt.includes(q) ? "" : "none";
    });
  });
}

// 5. Subtle interactive ink-ripple canvas behind the hero (press the crimson drop!)
const canvas = document.getElementById("cv-hero-ink");
const dropBtn = document.getElementById("bs-drop-btn");
if (canvas && !window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
  const ctx = canvas.getContext("2d");
  const ripples = [];

  function resize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = canvas.clientWidth * dpr;
    canvas.height = canvas.clientHeight * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }
  resize();
  window.addEventListener("resize", resize);

  function spawnRipple(x, y, maxR) {
    ripples.push({ x, y, r: 8, maxR, alpha: 0.36 });
  }

  // Initial gentle ink bloom from the drop
  setTimeout(() => {
    if (dropBtn) {
      const cr = canvas.getBoundingClientRect();
      const dr = dropBtn.getBoundingClientRect();
      spawnRipple(dr.left - cr.left + dr.width / 2, dr.top - cr.top + dr.height * 0.65, 340);
    }
  }, 180);

  if (dropBtn) {
    dropBtn.addEventListener("click", () => {
      const cr = canvas.getBoundingClientRect();
      const dr = dropBtn.getBoundingClientRect();
      const cx = dr.left - cr.left + dr.width / 2;
      const cy = dr.top - cr.top + dr.height * 0.65;
      spawnRipple(cx, cy, 420);
      setTimeout(() => spawnRipple(cx, cy, 260), 140);
    });
  }

  function frame() {
    ctx.clearRect(0, 0, canvas.clientWidth, canvas.clientHeight);
    for (let i = ripples.length - 1; i >= 0; i--) {
      const rp = ripples[i];
      rp.r += (rp.maxR - rp.r) * 0.045 + 1.1;
      rp.alpha *= 0.968;
      if (rp.alpha < 0.005 || rp.r >= rp.maxR) {
        ripples.splice(i, 1);
        continue;
      }
      ctx.beginPath();
      ctx.arc(rp.x, rp.y, rp.r, 0, Math.PI * 2);
      ctx.strokeStyle = `rgba(220, 31, 58, ${rp.alpha.toFixed(3)})`;
      ctx.lineWidth = 1.25;
      ctx.stroke();
    }
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
}
