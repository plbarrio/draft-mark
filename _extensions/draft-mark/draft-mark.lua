--[[
draft-mark.lua - adds a draft mark to the document output.

Reads a mark string from the document's own metadata and inserts it as a
visible label after the first heading, when the global show flag is on.

Standalone — no external dependencies.

Global flag (in the book's master YAML, passed via collection or metadata-file):
  draft-mark-show: true

Per-document mark (in each file's frontmatter):
  draft-mark: "rc1"

Two-stage design (so this also works per-source inside a `collection.lua`
build, where sources are run with `FORMAT=json` before the final format
is known):
  1. Insertion (Pandoc pass): always builds a generic Div.draftmark and
     places it after the first Header, regardless of FORMAT. A Div is a
     plain Pandoc block and survives a json/native round-trip untouched.
  2. Rendering (Div pass): only acts once FORMAT is a real output format,
     converting Div.draftmark into the format-native markup. No-ops for
     FORMAT=json/native, so it's safe to run at the per-source stage too.

Format behaviour:
  HTML/EPUB : Div.draftmark rendered natively by Pandoc (text-align: right via CSS)
  LaTeX     : \marginpar{mark} — overlay, no layout impact
  ConTeXt   : \draftmark{mark} via \definehighlight
  Typst     : #place(right, ...) — overlay, no layout impact

See copyright notice in file LICENSE.
]]

PANDOC_VERSION:must_be_at_least( { 2, 19, 1 } )


-- # Options

local Options = {
  show = false,
  mark = nil,
}

local function process_metadata(meta)
  if meta['draft-mark-show'] ~= nil then
    Options.show = meta['draft-mark-show'] == true
  end
  if meta['draft-mark'] then
    Options.mark = pandoc.utils.stringify(meta['draft-mark'])
  end
  return meta
end


-- # Mark insertion

--- Builds a format-agnostic Div.draftmark carrying the mark text.
--- The mark is kept both as content (for HTML/EPUB, rendered natively
--- via CSS) and as an attribute (for the rendering pass below, so it
--- doesn't need to re-extract text from content).
---
--- @param mark string
--- @return pandoc.Block
local function mark_div(mark)
  return pandoc.Div(
    pandoc.Blocks({ pandoc.Para(pandoc.Inlines({ pandoc.Str(mark) })) }),
    pandoc.Attr('', { 'draftmark' }, { { 'mark', mark } })
  )
end

--- True if doc.blocks already contains a Div.draftmark. Signals that this
--- document is an already-merged collection build (each source got its own
--- mark inserted during collection.lua's per-source pass) rather than a
--- single fresh document — in which case a further generic insertion here
--- would just duplicate/collide with the first chapter's own mark.
---
--- @param blocks pandoc.Blocks
--- @return boolean
local function has_existing_mark(blocks)
  for _, block in ipairs(blocks) do
    if block.t == 'Div' and block.classes:includes('draftmark') then
      return true
    end
  end
  return false
end

--- Inserts the mark Div after the first Header, or at the top if none.
--- Skips insertion if the document already carries a mark (see
--- has_existing_mark) — that case is left to a document-level mechanism
--- (e.g. a `draft-mark` template variable) instead.
---
--- @param doc pandoc.Pandoc
--- @return pandoc.Pandoc|nil
local function add_mark(doc)
  if not Options.show or not Options.mark then return nil end
  if has_existing_mark(doc.blocks) then return nil end

  local mb = mark_div(Options.mark)

  for i, block in ipairs(doc.blocks) do
    if block.t == 'Header' then
      doc.blocks:insert(i + 1, mb)
      return doc
    end
  end

  doc.blocks:insert(1, mb)
  return doc
end


-- # Mark rendering

--- Converts a Div.draftmark into the format-native markup. Runs after
--- insertion, once FORMAT is a real output format. HTML/EPUB need no
--- conversion (Div is already rendered natively); json/native (used by
--- collection.lua's per-source pass) are left untouched on purpose.
---
--- The mark is the user's own text, so it goes out as a Str between two raw
--- fragments rather than pasted into one string. Interpolating it lets any
--- character that means something in the target format break the output
--- instead of appearing in it: a `}` ends \marginpar early, a `]` closes
--- Typst's content block. Kept apart, Pandoc escapes it per format.
local WRAPPERS = {
  latex   = { '\\marginpar{\\color{gray}\\ttfamily\\small ', '}' },
  context = { '\\draftmark{',                                '}' },
  typst   = { '#place(right, dy: -1em, text(size: 0.8em, fill: gray, [', ']))' },
}

--- @param div pandoc.Div
--- @return pandoc.Block|nil
local function render_mark(div)
  if not div.classes:includes('draftmark') then return nil end

  local mark = div.attributes['mark']
  if not mark then return nil end

  local wrapper = WRAPPERS[FORMAT]
  if not wrapper then return nil end

  return pandoc.Para(pandoc.Inlines({
    pandoc.RawInline(FORMAT, wrapper[1]),
    pandoc.Str(mark),
    pandoc.RawInline(FORMAT, wrapper[2]),
  }))
end


-- # Entry point

return {
  { Meta   = process_metadata },
  { Pandoc = add_mark         },
  { Div    = render_mark      },
}
