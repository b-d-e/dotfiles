#!/usr/bin/osascript -l JavaScript
//
// Tile the terminal and peek.nvim's preview window side by side on the
// terminal's current screen, then hand focus back to the terminal.
//
//   osascript -l JavaScript peek-tile.js tile [ratio]
//   osascript -l JavaScript peek-tile.js restore
//
// peek.nvim's preview is a deno-webview window: it has no app bundle and no
// menu bar, so the OS tiling commands (Window > Move & Resize) can't reach it.
// We position it through the accessibility API instead. Note that macOS has no
// public API for *Split View* (the green-button fullscreen pair) — these are
// ordinary tiled windows on the desktop, which is as close as scripting gets.
//
// Requires: the terminal app must hold Accessibility permission
// (System Settings > Privacy & Security > Accessibility).

ObjC.import('AppKit')
ObjC.import('Foundation')

const PEEK_TITLE = 'Peek preview'
const STATE = $.NSString.stringWithString(
  '~/.local/state/nvim/peek-tile.json'
).stringByExpandingTildeInPath.js

const se = Application('System Events')

// --- geometry -------------------------------------------------------------
// NSScreen is bottom-left origin and y-up; the accessibility API is top-left
// origin and y-down, measured from the top of the *primary* screen.
function screens() {
  const all = $.NSScreen.screens.js
  const flipH = all[0].frame.size.height + all[0].frame.origin.y
  return all.map((s) => {
    const f = s.frame
    const v = s.visibleFrame
    return {
      frame: [f.origin.x, flipH - (f.origin.y + f.size.height), f.size.width, f.size.height],
      // visibleFrame excludes the menu bar and a docked Dock
      visible: [v.origin.x, flipH - (v.origin.y + v.size.height), v.size.width, v.size.height],
    }
  })
}

function screenFor(frame) {
  const cx = frame[0] + frame[2] / 2
  const cy = frame[1] + frame[3] / 2
  const all = screens()
  for (const s of all) {
    const [x, y, w, h] = s.frame
    if (cx >= x && cx < x + w && cy >= y && cy < y + h) return s
  }
  return all[0]
}

// --- window lookup --------------------------------------------------------
// Non-bundled processes can appear more than once in the System Events process
// list (and report a stale pid), so match on the window title and take the
// first hit rather than trusting the process identity.
function windowsOf(procName) {
  const out = []
  let procs
  try {
    procs = se.applicationProcesses.whose({ name: procName })()
  } catch (e) {
    return out
  }
  for (const p of procs) {
    let wins = []
    try {
      wins = p.windows()
    } catch (e) {
      continue
    }
    for (const w of wins) {
      let title = ''
      try {
        title = w.title() || ''
      } catch (e) {}
      out.push({ proc: p, win: w, title })
    }
  }
  return out
}

function peekWindow() {
  for (const c of windowsOf('deno')) if (c.title === PEEK_TITLE) return c
  return null
}

function waitForPeek(seconds) {
  const deadline = seconds * 10
  for (let i = 0; i < deadline; i++) {
    const c = peekWindow()
    if (c) return c
    delay(0.1)
  }
  return null
}

// The terminal is whatever was frontmost when we were invoked — nvim calls us
// just before telling peek to open, so the preview hasn't stolen focus yet.
function frontmostTerminal() {
  const procs = se.applicationProcesses.whose({ frontmost: true })()
  for (const p of procs) {
    const name = p.name()
    if (name === 'deno') continue
    // skip the titlebar accessory window AppKit reports alongside the real one
    const wins = p.windows()
    for (const w of wins) {
      const size = w.size()
      if (size[1] > 120) return { proc: p, win: w, name }
    }
  }
  return null
}

function setFrame(win, frame) {
  const [x, y, w, h] = frame.map(Math.round)
  win.position = [x, y]
  win.size = [w, h]
  // AppKit clamps a move that would push the window off-screen at its old
  // size, so re-apply the origin once the window is the right size.
  win.position = [x, y]
}

function getFrame(win) {
  const p = win.position()
  const s = win.size()
  return [p[0], p[1], s[0], s[1]]
}

function isFullScreen(win) {
  try {
    return win.attributes.byName('AXFullScreen').value() === true
  } catch (e) {
    return false
  }
}

function setFullScreen(win, value) {
  try {
    win.attributes.byName('AXFullScreen').value = value
    delay(1.2) // the fullscreen transition is animated
    return true
  } catch (e) {
    return false
  }
}

function writeState(obj) {
  const dir = $(STATE).stringByDeletingLastPathComponent
  $.NSFileManager.defaultManager
    .createDirectoryAtPathWithIntermediateDirectoriesAttributesError(dir, true, $(), null)
  $.NSString.stringWithString(JSON.stringify(obj)).writeToFileAtomicallyEncodingError(
    STATE, true, $.NSUTF8StringEncoding, null
  )
}

function readState() {
  const s = $.NSString.stringWithContentsOfFileEncodingError(STATE, $.NSUTF8StringEncoding, null)
  if (!s.js) return null
  try {
    return JSON.parse(s.js)
  } catch (e) {
    return null
  }
}

// --- commands -------------------------------------------------------------
function tile(ratio) {
  const term = frontmostTerminal()
  if (!term) return 'no terminal window in front'

  const termWasFullScreen = isFullScreen(term.win)
  // A fullscreen terminal owns its own Space; the preview would open on the
  // desktop Space and never be visible beside it. Drop out of fullscreen first.
  if (termWasFullScreen) setFullScreen(term.win, false)

  writeState({ app: term.name, frame: getFrame(term.win), fullscreen: termWasFullScreen })

  const peek = waitForPeek(10)
  // Nothing turned up — don't leave the terminal sitting outside fullscreen
  // because of a preview that never opened.
  if (!peek) {
    restore()
    return 'timed out waiting for the peek window'
  }

  const [sx, sy, sw, sh] = screenFor(getFrame(term.win)).visible
  const split = Math.round(sw * ratio)

  setFrame(term.win, [sx, sy, split, sh])
  setFrame(peek.win, [sx + split, sy, sw - split, sh])

  // Hand focus back: opening the preview activates deno and macOS pulls the
  // keyboard away from the terminal, which is the whole annoyance here.
  se.applicationProcesses.whose({ name: term.name })()[0].frontmost = true
  return 'tiled'
}

function restore() {
  const st = readState()
  if (!st) return 'no saved layout'
  const procs = se.applicationProcesses.whose({ name: st.app })()
  if (!procs.length) return 'terminal not running'
  const wins = procs[0].windows().filter((w) => w.size()[1] > 120)
  if (!wins.length) return 'no terminal window'
  if (st.fullscreen) {
    setFullScreen(wins[0], true)
  } else {
    setFrame(wins[0], st.frame)
  }
  procs[0].frontmost = true
  return 'restored'
}

function run(argv) {
  const cmd = argv[0] || 'tile'
  if (cmd === 'restore') return restore()
  const ratio = argv[1] ? parseFloat(argv[1]) : 0.5
  return tile(isFinite(ratio) && ratio > 0.1 && ratio < 0.9 ? ratio : 0.5)
}
