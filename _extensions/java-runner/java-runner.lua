-- java-runner.lua
-- {.java .runnable} → ACE editor + terminal-style I/O console
-- {.processing .runnable} → plain textarea + canvas
--
-- Usage in _quarto.yml:
--   java-runner:
--     server-url: "https://your-service.railway.app"

local server_url = "https://YOUR-RAILWAY-URL.railway.app"
local counter    = 0

local function esc(s)
  return s:gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;')
end

-- ── CSS ──────────────────────────────────────────────────────────────────────

local CSS = [[<style id="java-runner-styles">
.sr-only{position:absolute;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;border:0}

/* ── Colour tokens ───────────────────────────────────────────────────────── */
/* Light mode: hardcoded — RevealJS Night theme keeps --r-background-color   */
/* dark even when theme-toggle switches to light, so we can't rely on it.    */
.jr-block {
  --jr-bg:        #ffffff;
  --jr-chrome:    #e2e8f0;
  --jr-border:    rgba(30, 41, 59, 0.25);
  --jr-text:      #1e293b;
  --jr-accent:    #2563eb;
  --jr-editor:    #f8fafc;
  --jr-code-text: #1e293b;
}
/* Dark mode: follow the RevealJS Night theme variables */
body.jr-dark .jr-block {
  --jr-bg:        var(--r-background-color, #191919);
  --jr-chrome:    color-mix(in srgb, var(--r-background-color, #191919) 88%, white 12%);
  --jr-border:    rgba(255, 255, 255, 0.15);
  --jr-text:      var(--r-main-color, #eeeeee);
  --jr-accent:    var(--r-link-color, #42affa);
  --jr-editor:    #1e1e2e;
  --jr-code-text: #cdd6f4;
}

/* ── Block container ─────────────────────────────────────────────────────── */
.jr-block {
  display: flex !important; flex-direction: column !important; gap: 0 !important;
  margin: 0.5rem 0 !important; border: 2px solid var(--jr-border) !important;
  border-radius: 6px !important; overflow: hidden !important;
  background: var(--jr-bg) !important;
  font-size: 0.85rem !important; text-align: left !important; box-sizing: border-box !important;
}

/* ── Toolbar ─────────────────────────────────────────────────────────────── */
.jr-block .jr-toolbar {
  display: flex !important; align-items: center !important;
  justify-content: space-between !important; padding: 0.3rem 0.6rem !important;
  background: var(--jr-chrome) !important; border-bottom: 1px solid var(--jr-border) !important;
  flex-shrink: 0 !important;
}
.jr-block .jr-lang-badge {
  font-size: 0.7rem !important; font-weight: 700 !important;
  letter-spacing: 0.05em !important; text-transform: uppercase !important;
  color: var(--jr-text) !important; opacity: 0.6 !important; background: none !important;
}

/* ── Buttons ─────────────────────────────────────────────────────────────── */
.jr-block .jr-run-btn {
  display: inline-flex !important; align-items: center !important; gap: 0.3rem !important;
  padding: 0.25rem 0.75rem !important; background: #2d6a4f !important;
  color: #d8f3dc !important; border: 2px solid #52b788 !important;
  border-radius: 4px !important; font-size: 0.8rem !important;
  font-weight: 600 !important; cursor: pointer !important; line-height: 1.4 !important;
}
.jr-block .jr-run-btn:hover        { background: #40916c !important; }
.jr-block .jr-run-btn:focus-visible { outline: 3px solid var(--jr-accent) !important; outline-offset: 2px !important; }
.jr-block .jr-run-btn:disabled     { opacity: 0.6 !important; cursor: not-allowed !important; }

.jr-block .jr-pause-btn {
  display: inline-flex !important; align-items: center !important; gap: 0.3rem !important;
  padding: 0.25rem 0.75rem !important; background: #4a4e69 !important;
  color: #c9cde0 !important; border: 2px solid #9a8ec4 !important;
  border-radius: 4px !important; font-size: 0.8rem !important;
  font-weight: 600 !important; cursor: pointer !important; line-height: 1.4 !important;
}
.jr-block .jr-pause-btn:hover       { background: #5c5f85 !important; }
.jr-block .jr-pause-btn:focus-visible { outline: 3px solid var(--jr-accent) !important; outline-offset: 2px !important; }
.jr-block .jr-pause-btn:disabled    { opacity: 0.4 !important; cursor: not-allowed !important; }

/* ── CodeMirror 6 editor container ──────────────────────────────────────── */
/* CM6 owns its own height; we constrain via the inner .cm-editor element.  */
.jr-block .jr-ace-editor .cm-editor {
  min-height: 7.5rem !important;   /* ≈ 5 lines  */
  max-height: 30rem  !important;   /* ≈ 20 lines */
  font-size: 13px !important;
}
.jr-block .jr-ace-editor .cm-scroller {
  overflow: auto !important;
  font-family: 'Fira Code','Cascadia Code','Consolas',monospace !important;
  line-height: 1.5 !important;
}


/* ── Terminal — single scrolling area, input inline with output ──────────── */
.jr-block .jr-terminal {
  background: var(--jr-editor) !important;
  border-top: 2px solid var(--jr-border) !important;
  flex-shrink: 0 !important; display: flex !important; flex-direction: column !important;
}
/* Title bar with traffic-light dots */
.jr-block .jr-terminal-bar {
  background: var(--jr-chrome) !important;
  border-bottom: 1px solid var(--jr-border) !important;
  display: flex !important; align-items: center !important;
  gap: 5px !important; padding: 0.3rem 0.6rem !important; flex-shrink: 0 !important;
}
.jr-block .jr-dot { width: 11px !important; height: 11px !important; border-radius: 50% !important; flex-shrink: 0 !important; }
.jr-block .jr-dot-r { background: #ff5f57 !important; }
.jr-block .jr-dot-y { background: #ffbd2e !important; }
.jr-block .jr-dot-g { background: #28c840 !important; }
.jr-block .jr-terminal-title {
  font-size: 0.68rem !important; font-weight: 600 !important;
  letter-spacing: 0.06em !important; text-transform: uppercase !important;
  color: var(--jr-text) !important; opacity: 0.5 !important; margin-left: 4px !important;
}
/* The single unified output+input scrolling area */
.jr-block .jr-terminal-out {
  margin: 0 !important; padding: 0.55rem 0.75rem !important;
  min-height: 3rem !important; max-height: 16rem !important;
  font-family: 'Fira Code','Cascadia Code','Consolas',monospace !important;
  font-size: 0.82rem !important; line-height: 1.6 !important;
  color: var(--jr-code-text) !important; white-space: pre-wrap !important;
  word-break: break-word !important; overflow-y: auto !important;
  scrollbar-width: thin !important; scrollbar-color: var(--jr-border) transparent !important;
}
.jr-block .jr-terminal-out::-webkit-scrollbar { width: 6px !important; }
.jr-block .jr-terminal-out::-webkit-scrollbar-thumb { background: var(--jr-border) !important; border-radius: 3px !important; }
.jr-block .jr-terminal-out::-webkit-scrollbar-track { background: transparent !important; }
.jr-block .jr-terminal-out:focus-visible { outline: 2px solid var(--jr-accent) !important; outline-offset: -2px !important; }
/* Idle hint */
.jr-block .jr-terminal-out:empty::before {
  content: attr(data-hint) !important;
  color: var(--jr-text) !important; opacity: 0.35 !important; font-style: italic !important;
}
/* Stderr text */
.jr-block .jr-stderr { color: #dc2626 !important; }
/* Live input line — appended inside jr-terminal-out while program runs */
.jr-block .jr-input-line {
  display: flex !important; align-items: baseline !important;
  white-space: pre !important;
}
.jr-block .jr-terminal-ps {
  font-family: 'Fira Code','Cascadia Code','Consolas',monospace !important;
  font-size: 0.82rem !important; line-height: 1.6 !important;
  color: var(--jr-accent) !important; margin-right: 0.3rem !important;
  flex-shrink: 0 !important; user-select: none !important;
}
/* The live <input> inside the input line */
.jr-block .jr-stdin-live {
  flex: 1 !important; min-width: 2ch !important;
  background: transparent !important; border: none !important;
  color: var(--jr-code-text) !important;
  font-family: 'Fira Code','Cascadia Code','Consolas',monospace !important;
  font-size: 0.82rem !important; line-height: 1.6 !important;
  padding: 0 !important; outline: none !important;
  caret-color: var(--jr-accent) !important;
}
/* Echoed input line — shown after user presses Enter */
.jr-block .jr-echo-line { color: var(--jr-accent) !important; white-space: pre-wrap !important; }

/* ── Processing canvas ───────────────────────────────────────────────────── */
.jr-block .jr-canvas-wrap {
  border-top: 1px solid var(--jr-border) !important; display: flex !important;
  align-items: center !important; justify-content: center !important;
  padding: 0.5rem !important; background: var(--jr-bg) !important;
  flex-shrink: 0 !important;
}
.jr-block .jr-canvas-wrap canvas { display: block !important; }

/* ── Processing output area ──────────────────────────────────────────────── */
.jr-block .jr-output-wrap { border-top: 1px solid var(--jr-border) !important; flex-shrink: 0 !important; }
.jr-block .jr-output-label {
  padding: 0.2rem 0.6rem !important; font-size: 0.7rem !important; font-weight: 700 !important;
  letter-spacing: 0.05em !important; text-transform: uppercase !important;
  color: var(--jr-text) !important; opacity: 0.7 !important;
  background: var(--jr-chrome) !important; margin: 0 !important;
}
.jr-block .jr-output {
  margin: 0 !important; padding: 0.5rem 0.6rem !important;
  min-height: 2rem !important; max-height: 12rem !important;
  font-family: 'Fira Code','Cascadia Code','Consolas',monospace !important;
  font-size: 0.82rem !important; line-height: 1.5 !important;
  color: #1e293b !important; background: #f8fafc !important;
  white-space: pre-wrap !important; word-break: break-word !important;
  border: none !important; overflow-y: auto !important;
}
.jr-block .jr-output[data-status="error"]   { color: #fc8181 !important; }
.jr-block .jr-output[data-status="running"] { font-style: italic !important; opacity: 0.7 !important; }

/* ── Suppress Quarto's native <pre class="sourceCode"> ──────────────────── */
.jr-block + div.sourceCode, .jr-block + pre.sourceCode { display: none !important; }
div.sourceCode:has(+ .jr-block), pre.sourceCode:has(+ .jr-block) { display: none !important; }

</style>]]

-- ── JavaScript ───────────────────────────────────────────────────────────────

local function JS(srv_url)
  return string.format([[<script type="module">
const SERVER = %q;

// ── Initialise all blocks ─────────────────────────────────────────────────
function initAll() {
  document.querySelectorAll('.jr-block').forEach(initBlock);

  // CM6 handles its own sizing — no resize() needed on slide change.
  const wireReveal = () => { /* no-op — kept for future hooks */ };
  if (document.readyState === 'complete') wireReveal();
  else window.addEventListener('load', wireReveal);
}

function initBlock(block) {
  if (block.dataset.jrInit) return;
  block.dataset.jrInit = '1';

  const type     = block.dataset.type;
  const runBtn   = block.querySelector('.jr-run-btn');
  const pauseBtn = block.querySelector('.jr-pause-btn');

  // ── CodeMirror 6 editor (all blocks) ─────────────────────────────────────
  let editor = null;   // CM6 EditorView
  const aceDiv = block.querySelector('.jr-ace-editor');

  if (aceDiv && window.CM) {
    const {
      EditorView, EditorState, Compartment,
      keymap, lineNumbers, highlightActiveLine, drawSelection,
      history, historyKeymap, defaultKeymap, indentWithTab,
      syntaxHighlighting, defaultHighlightStyle, indentOnInput, bracketMatching, indentUnit,
      closeBrackets, closeBracketsKeymap,
      java,
      oneDark,
    } = window.CM;

    const isDark    = () => document.body.classList.contains('jr-dark');
    const themeComp = new Compartment();

    // Light theme: hardcoded values matching the light-mode CSS tokens above
    const lightTheme = EditorView.theme({
      '&':                         { background: '#f8fafc', color: '#1e293b' },
      '.cm-content':               { caretColor: '#2563eb' },
      '.cm-cursor,.cm-dropCursor': { borderLeftColor: '#2563eb' },
      '.cm-gutters':               { background: '#e2e8f0', color: '#64748b',
                                     borderRight: '1px solid rgba(30,41,59,0.25)' },
      '.cm-activeLineGutter':      { background: '#cbd5e1' },
      '.cm-activeLine':            { background: 'rgba(30,41,59,0.04)' },
      '&.cm-focused .cm-selectionBackground, .cm-selectionBackground, ::selection':
                                   { background: 'rgba(37,99,235,0.15)' },
    });

    // Initial code lives as text content of the div (HTML-escaped by Lua)
    const initialCode = sessionStorage.getItem('jr-' + block.id) ?? aceDiv.textContent.trim();
    aceDiv.textContent = '';   // CM6 owns this div from here on

    editor = new EditorView({
      parent: aceDiv,
      state: EditorState.create({
        doc: initialCode,
        extensions: [
          lineNumbers(),
          highlightActiveLine(),
          drawSelection(),
          bracketMatching(),
          closeBrackets(),
          indentUnit.of("    "),    // 4-space indentation
          EditorState.tabSize.of(4), // tab character display width
          indentOnInput(),
          history(),
          syntaxHighlighting(defaultHighlightStyle, { fallback: true }),
          java(),           // Java syntax for both Java and Processing (Processing is Java-like)
          themeComp.of(isDark() ? oneDark : lightTheme),
          keymap.of([
            indentWithTab,          // Tab → indent; press Escape first to release Tab
            ...closeBracketsKeymap,
            ...defaultKeymap,
            ...historyKeymap,
          ]),
          EditorView.updateListener.of(u => {
            if (u.docChanged)
              sessionStorage.setItem('jr-' + block.id, u.state.doc.toString());
          }),
          // stopPropagation keeps slide navigation keys from reaching RevealJS
          // without calling Reveal.configure() which triggers a theme re-sync
          EditorView.domEventHandlers({
            keydown: (e) => { e.stopPropagation(); },
          }),
        ],
      }),
    });

    // Enter on the outer div activates editing
    editor.dom.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && document.activeElement === editor.dom) {
        e.preventDefault();
        editor.focus();   // moves focus into the contentDOM
      }
    });

    // Escape on contentDOM: stop propagation HERE before it bubbles to RevealJS.
    // We can't rely on domEventHandlers (CM6 skips it after blur) so we catch it
    // directly on the innermost element, where the editor still has focus.
    editor.contentDOM.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        e.stopPropagation();   // prevents bubble to document where RevealJS listens
        editor.contentDOM.blur();
      }
    });

    aceDiv.setAttribute('aria-description',
      'Code editor. Press Enter to start editing. Tab indents. Press Escape to stop editing and restore Tab navigation.');

    // Switch theme when dark-mode toggle fires
    new MutationObserver(() => {
      editor.dispatch({ effects: themeComp.reconfigure(isDark() ? oneDark : lightTheme) });
    }).observe(document.body, { attributes: true, attributeFilter: ['class'] });
  }

  // Output element — terminal-out for Java, jr-output pre for Processing
  const out = block.querySelector('.jr-terminal-out') || block.querySelector('.jr-output');

  // ── Run button ────────────────────────────────────────────────────────────
  let processingInstance = null;
  let looping = true;

  runBtn.addEventListener('click', async () => {
    const code = editor ? editor.state.doc.toString().trim() : '';
    if (!code) return;

    if (type === 'java') {
      runBtn.disabled = true;
      runBtn.setAttribute('aria-busy', 'true');
      out.innerHTML = '';
      delete out.dataset.status;
      await runJava(code, out);
      runBtn.disabled = false;
      runBtn.setAttribute('aria-busy', 'false');
    } else {
      runBtn.disabled = true;
      runBtn.setAttribute('aria-busy', 'true');
      if (processingInstance) { try { processingInstance.exit(); } catch(_) {} }
      if (pauseBtn) { pauseBtn.disabled = true; pauseBtn.textContent = '⏸ Pause'; pauseBtn.setAttribute('aria-pressed','false'); }

      const canvas     = block.querySelector('canvas');
      const canvasWrap = block.querySelector('.jr-canvas-wrap');
      try {
        processingInstance = new Processing(canvas, code);
        canvasWrap.style.display = 'flex';

        // After Processing runs size(), fit canvas width to the container
        // (preserving aspect ratio) so there is no horizontal overflow.
        // Height is left at the sketch's native size — the {.scrollable} slide
        // handles vertical scrolling if the canvas is taller than the viewport.
        requestAnimationFrame(() => {
          const sw = canvas.width, sh = canvas.height;
          if (sw <= 1 || sh <= 1) return;
          const pad    = 16; // 2×0.5rem padding inside canvas-wrap
          const availW = canvasWrap.clientWidth - pad;
          if (availW > 0 && sw > availW) {
            canvas.style.width  = availW + 'px';
            canvas.style.height = Math.round(sh * availW / sw) + 'px';
          } else {
            canvas.style.width  = sw + 'px';
            canvas.style.height = sh + 'px';
          }
        });

        looping = true;
        if (pauseBtn) pauseBtn.disabled = false;
      } catch (err) {
        out.innerHTML = '';
        out.textContent = 'Processing error: ' + err.message;
      }
      runBtn.disabled = false;
      runBtn.setAttribute('aria-busy', 'false');
    }
  });

  // ── Pause / Resume (Processing) ───────────────────────────────────────────
  if (pauseBtn) {
    pauseBtn.addEventListener('click', () => {
      if (!processingInstance) return;
      if (looping) {
        processingInstance.noLoop(); looping = false;
        pauseBtn.setAttribute('aria-pressed','true'); pauseBtn.textContent = '▶ Resume';
      } else {
        processingInstance.loop(); looping = true;
        pauseBtn.setAttribute('aria-pressed','false'); pauseBtn.textContent = '⏸ Pause';
      }
    });
  }
}

// ── Java execution — real-time WebSocket terminal ─────────────────────────
// The terminal area (out) is a single scrolling div.  As the program runs:
//   • stdout text is appended as plain text nodes
//   • stderr is appended as red <span> nodes
//   • an input line (› ...) is kept at the bottom; Enter sends to server
//   • when the user presses Enter the typed line is echoed in accent colour
//   • when the program exits the input line is removed
async function runJava(code, out) {
  const wsUrl = SERVER.replace(/^http/, 'ws') + '/run/java/ws';

  // Reference to the live input line element (only one at a time)
  let inputLine = null;

  // Append text BEFORE the live input line so it stays at the bottom
  function appendText(text) {
    out.insertBefore(document.createTextNode(text),  inputLine);
    out.scrollTop = out.scrollHeight;
  }
  function appendError(text) {
    const s = document.createElement('span');
    s.className = 'jr-stderr';
    s.textContent = text;
    out.insertBefore(s, inputLine);
    out.scrollTop = out.scrollHeight;
  }

  function showInput(ws) {
    if (inputLine) return;            // already showing one

    const line   = document.createElement('div');
    line.className = 'jr-input-line';

    const ps = document.createElement('span');
    ps.className = 'jr-terminal-ps';
    ps.setAttribute('aria-hidden', 'true');
    ps.textContent = '›';

    const inp = document.createElement('input');
    inp.type = 'text';
    inp.className = 'jr-stdin-live';
    inp.setAttribute('aria-label', 'Program input — press Enter to send');
    inp.autocomplete = 'off';
    inp.autocorrect  = 'off';
    inp.autocapitalize = 'off';
    inp.spellcheck   = false;

    inp.addEventListener('keydown', (e) => {
      e.stopPropagation(); // prevent slide navigation while typing
      if (e.key !== 'Enter') return;
      e.preventDefault();
      const value = inp.value;

      // Replace live input line with an immutable echo line
      const echo = document.createElement('div');
      echo.className = 'jr-echo-line';
      echo.textContent = '› ' + value;
      line.replaceWith(echo);
      inputLine = null;

      // Send to server
      if (ws.readyState === WebSocket.OPEN)
        ws.send(JSON.stringify({ type: 'stdin', text: value + '\n' }));

      out.scrollTop = out.scrollHeight;
    });

    line.appendChild(ps);
    line.appendChild(inp);
    out.appendChild(line);
    inputLine = line;
    inp.focus();
    out.scrollTop = out.scrollHeight;
  }

  function removeInput() {
    if (inputLine) { inputLine.remove(); inputLine = null; }
  }

  return new Promise((resolve) => {
    let ws;
    try {
      ws = new WebSocket(wsUrl);
    } catch (err) {
      out.textContent = 'Could not connect: ' + err.message;
      resolve(); return;
    }

    ws.addEventListener('open', () => {
      ws.send(JSON.stringify({ type: 'run', code }));
    });

    ws.addEventListener('message', (event) => {
      const msg = JSON.parse(event.data);
      if (msg.type === 'status') {
        // Show compile/run status as faint italic text (replaced by real output)
        if (!inputLine) {
          // Use a temporary placeholder that gets replaced by first stdout
          out._statusNode = document.createTextNode(
            msg.text === 'compiling' ? 'Compiling…\n' : ''
          );
          out.appendChild(out._statusNode);
        }
      } else if (msg.type === 'stdout') {
        // Remove the status placeholder on first real output
        if (out._statusNode) { out._statusNode.remove(); delete out._statusNode; }
        appendText(msg.text);
        // Show the input line (if not already visible) so the student can type
        if (!inputLine) showInput(ws);
      } else if (msg.type === 'stderr') {
        if (out._statusNode) { out._statusNode.remove(); delete out._statusNode; }
        appendError(msg.text);
      } else if (msg.type === 'done') {
        removeInput();
        if (out._statusNode) { out._statusNode.remove(); delete out._statusNode; }
        resolve();
      }
    });

    ws.addEventListener('error', () => {
      appendError(
        'Connection error — is the server running?\n' +
        'Server: ' + SERVER + '\n' +
        'Check the browser console (F12) for details.'
      );
      removeInput();
      resolve();
    });

    ws.addEventListener('close', () => {
      removeInput();
      resolve();
    });
  });
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', initAll);
} else {
  initAll();
}

</script>]], srv_url)
end

-- ── HTML templates ────────────────────────────────────────────────────────────

local function java_block(id, code)
  return string.format([[<div class="jr-block" id="%s" data-type="java">
  <div class="jr-toolbar">
    <span class="jr-lang-badge" aria-hidden="true">Java</span>
    <button type="button" class="jr-run-btn" aria-label="Run Java code">&#x25B6; Run</button>
  </div>
  <div class="jr-editor-wrap">
    <div id="%s-ace" class="jr-ace-editor" aria-label="Java source code editor">%s</div>
  </div>
  <div class="jr-terminal">
    <div class="jr-terminal-bar">
      <span class="jr-dot jr-dot-r" aria-hidden="true"></span>
      <span class="jr-dot jr-dot-y" aria-hidden="true"></span>
      <span class="jr-dot jr-dot-g" aria-hidden="true"></span>
      <span class="jr-terminal-title" aria-hidden="true">Terminal</span>
    </div>
    <div class="jr-terminal-out" role="log" aria-live="polite"
         aria-label="Program terminal" tabindex="0"
         data-hint="Click ▶ Run — if the program asks for input, type here and press Enter"></div>
  </div>
</div>]], id, id, esc(code))
end

local function processing_block(id, code)
  return string.format([[<div class="jr-block" id="%s" data-type="processing">
  <div class="jr-toolbar">
    <span class="jr-lang-badge" aria-hidden="true">Processing</span>
    <div style="display:flex;gap:0.5rem">
      <button type="button" class="jr-run-btn" aria-label="Run Processing sketch">&#x25B6; Run</button>
      <button type="button" class="jr-pause-btn" aria-label="Pause or resume animation"
              aria-pressed="false" disabled>&#x23F8; Pause</button>
    </div>
  </div>
  <div class="jr-editor-wrap">
    <div id="%s-ace" class="jr-ace-editor" aria-label="Processing source code editor">%s</div>
  </div>
  <div class="jr-canvas-wrap" style="display:none">
    <canvas aria-label="Processing sketch output" width="1" height="1"></canvas>
  </div>
  <div class="jr-output-wrap">
    <div class="jr-output-label" id="%s-lbl">Errors</div>
    <pre class="jr-output" role="log" aria-live="assertive"
         aria-label="Sketch errors" aria-labelledby="%s-lbl" tabindex="0"></pre>
  </div>
</div>]], id, id, esc(code), id, id)
end

-- ── Filter entry points ───────────────────────────────────────────────────────

function Meta(meta)
  local jr = meta["java-runner"]
  if jr and jr["server-url"] then
    server_url = pandoc.utils.stringify(jr["server-url"])
  end

  quarto.doc.include_text("in-header", CSS)

  -- CodeMirror 6 bundle (vendored — Quarto copies it and resolves the path)
  quarto.doc.add_html_dependency({
    name    = "codemirror6",
    version = "1.0.0",
    scripts = {{ path = "codemirror.bundle.js" }},
  })

  -- Processing.js (classic script, must also precede our module)
  quarto.doc.include_text("in-header",
    '<script src="https://cdnjs.cloudflare.com/ajax/libs/processing.js/1.6.6/processing.min.js" crossorigin="anonymous"></script>')

  quarto.doc.include_text("before-body", JS(server_url))

  return meta
end

function CodeBlock(el)
  local is_java       = el.classes:includes("java")       and el.classes:includes("runnable")
  local is_processing = el.classes:includes("processing") and el.classes:includes("runnable")
  if not is_java and not is_processing then return nil end

  counter = counter + 1
  local id = "jr-" .. counter

  if is_java then
    return pandoc.RawBlock("html", java_block(id, el.text))
  else
    return pandoc.RawBlock("html", processing_block(id, el.text))
  end
end
