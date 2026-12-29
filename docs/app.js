// Interactive TUI preview tabs
document.querySelectorAll(".tui-tab").forEach((btn) => {
  btn.addEventListener("click", () => {
    const target = btn.getAttribute("data-tab");
    document.querySelectorAll(".tui-tab").forEach((b) => {
      b.classList.remove("active");
      b.setAttribute("aria-selected", "false");
    });
    document.querySelectorAll(".tui-pane").forEach((p) => p.classList.remove("active"));
    btn.classList.add("active");
    btn.setAttribute("aria-selected", "true");
    const pane = document.getElementById(`pane-${target}`);
    if (pane) pane.classList.add("active");
  });
});

// Copy-to-clipboard buttons on code snippets
document.querySelectorAll("[data-copy]").forEach((btn) => {
  btn.addEventListener("click", async () => {
    const pre = btn.parentElement?.querySelector("pre");
    if (!pre) return;
    try {
      await navigator.clipboard.writeText(pre.innerText);
      const prev = btn.textContent;
      btn.textContent = "Copied!";
      setTimeout(() => {
        btn.textContent = prev;
      }, 1500);
    } catch {
      btn.textContent = "Select to copy";
    }
  });
});

// Live search filter for keybindings & slash commands tables
const filterInput = document.getElementById("cmd-filter");
if (filterInput) {
  filterInput.addEventListener("input", () => {
    const q = filterInput.value.trim().toLowerCase();
    document.querySelectorAll(".filterable-table tbody tr").forEach((row) => {
      const text = row.textContent?.toLowerCase() || "";
      row.style.display = !q || text.includes(q) ? "" : "none";
    });
  });
}

// Highlight active sidebar doc section on scroll
const docLinks = Array.from(document.querySelectorAll(".docs-nav .doc-link[href^='#']"));
const sections = docLinks
  .map((link) => document.querySelector(link.getAttribute("href")))
  .filter(Boolean);

if (sections.length > 0 && "IntersectionObserver" in window) {
  const obs = new IntersectionObserver(
    (entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        const id = `#${entry.target.id}`;
        docLinks.forEach((l) => l.classList.toggle("active", l.getAttribute("href") === id));
      });
    },
    { rootMargin: "-20% 0px -65% 0px" }
  );
  sections.forEach((sec) => obs.observe(sec));
}
