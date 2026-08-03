-- theme-toggle.lua
-- Adds a ☽/☀ floating button (bottom-right) to RevealJS presentations.
-- Clicking toggles body.jr-dark, which switches the slide palette to dark.
-- The default (no class) is your light theme; dark is the alternative.
--
-- Dark-mode slide colours are defined below as generic fallback defaults.
-- Override them in your custom CSS with body.jr-dark .reveal { ... } rules
-- and your own values will take precedence (higher specificity).
--
-- If java-runner is also active, the code-area colours switch with the
-- theme automatically (body.jr-dark .jr-block is defined here).
--
-- Preference persists across page refreshes via localStorage.

local CSS = [[<style id="theme-toggle-styles">

/* ── Toggle button ─────────────────────────────────────────────────────── */
#jr-theme-btn {
  position: fixed !important;
  bottom: 0.9rem !important;
  right: 0.9rem !important;
  z-index: 10000 !important;
  width: 2rem !important;
  height: 2rem !important;
  border-radius: 50% !important;
  background: rgba(128,128,128,0.25) !important;
  border: 1.5px solid rgba(128,128,128,0.45) !important;
  font-size: 0.95rem !important;
  line-height: 1 !important;
  cursor: pointer !important;
  display: flex !important;
  align-items: center !important;
  justify-content: center !important;
  backdrop-filter: blur(4px) !important;
  color: inherit !important;
}
#jr-theme-btn:hover       { background: rgba(128,128,128,0.45) !important; }
#jr-theme-btn:focus-visible {
  outline: 3px solid var(--r-link-color, #42affa) !important;
  outline-offset: 2px !important;
}

/* ── Dark palette — fallback defaults ───────────────────────────────────
   Override in your custom CSS with body.jr-dark .reveal { ... } to match
   your own colour scheme.  Your stylesheet wins (higher specificity).    */
body.jr-dark .reveal {
  --r-background-color:           #0f172a !important;
  --r-main-color:                 #e2e8f0 !important;
  --r-heading-color:              #4ec9c7 !important;
  --r-link-color:                 #7ab3cc !important;
  --r-selection-background-color: #334155 !important;
  --r-selection-color:            #f8fafc !important;
}
body.jr-dark .reveal-viewport,
body.jr-dark .reveal .slide-background { background: #0f172a !important; }
body.jr-dark .reveal .slide-number     { color: #94a3b8 !important; }
body.jr-dark .reveal .controls         { color: #7ab3cc !important; }
body.jr-dark .reveal .progress span    { background: #7ab3cc !important; }

/* ── java-runner code areas in dark mode ───────────────────────────────
   No effect if java-runner filter is not also active.                   */
body.jr-dark .jr-block {
  --jr-editor:    #1e2840;
  --jr-code-text: #e2e8f0;
  --jr-canvas:    #0f0f1a;
}

</style>]]

local JS = [[<script type="module">
// ── Theme toggle — light (default) / dark (body.jr-dark) ─────────────────
// ☽ = click to go dark  |  ☀ = click to go light
// Preference persists in localStorage across page refreshes.
(function () {
  const KEY = 'jr-theme';
  const btn = document.createElement('button');
  btn.id   = 'jr-theme-btn';
  btn.type = 'button';

  const apply = (dark) => {
    document.body.classList.toggle('jr-dark', dark);
    btn.textContent = dark ? '☀' : '☽';
    btn.setAttribute('aria-label', dark ? 'Switch to light theme' : 'Switch to dark theme');
    try { localStorage.setItem(KEY, dark ? 'dark' : 'light'); } catch (_) {}
  };

  btn.addEventListener('click', () => apply(!document.body.classList.contains('jr-dark')));

  const attach = () => {
    document.body.appendChild(btn);
    apply(localStorage.getItem(KEY) === 'dark');
  };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', attach);
  else attach();
})();
</script>]]

function Meta(meta)
  quarto.doc.include_text("in-header", CSS)
  quarto.doc.include_text("before-body", JS)
  return meta
end
