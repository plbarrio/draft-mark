--[[
draft-mark.lua - adds a draft mark inline at the end of the first heading.

Reads a mark string from the document's own metadata and appends it
as an inline element to the first Header, when the global show flag is on.

Standalone — no external dependencies.

Global flag (in the book's master YAML, passed via collection or metadata-file):
  draft-mark-show: true

Per-document mark (in each file's frontmatter):
  draft-mark: "rc1"

Format behaviour:
  HTML/EPUB : <span class="draftmark">mark</span> inside the heading
  LaTeX     : \marginpar{\color{gray}\ttfamily\small mark}
  ConTeXt   : \draftmark{mark} via \definehighlight
  Typst     : #DraftMark[mark] — define DraftMark in your .typ file

Define in your style files:
  CSS:     .draftmark { float: right; font-size: 0.75em; color: #999; }
  LaTeX:   \usepackage{xcolor} (marginpar is LaTeX base)
  ConTeXt: \definehighlight[draftmark][style=\tfx, color=gray]
  Typst:   #let DraftMark(body) = place(right + top, text(fill: gray, size: 0.9em, body))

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


-- # Mark inline

--- Builds the mark inline appropriate for the current format.
---
--- @param mark string
--- @return pandoc.Inline|nil
local function mark_inline(mark)
  if FORMAT == 'html' or FORMAT == 'epub' then
    return pandoc.Span(
      pandoc.Inlines({ pandoc.Str(mark) }),
      pandoc.Attr('', { 'draftmark' })
    )

  elseif FORMAT == 'latex' then
    return pandoc.RawInline('latex', '\\DraftMark{' .. mark .. '}')

  elseif FORMAT == 'context' then
    return pandoc.RawInline('context',
      '\\draftmark{' .. mark .. '}')

  elseif FORMAT == 'typst' then
    return pandoc.RawInline('typst',
      '#DraftMark[' .. mark .. ']')

  else
    return nil
  end
end


-- # Mark insertion

--- Appends the mark inline to the first Header in the document.
--- Falls back to inserting a Para at the top if no Header is found.
---
--- @param doc pandoc.Pandoc
--- @return pandoc.Pandoc|nil
local function add_mark(doc)
  if FORMAT == 'json' then return nil end
  if not Options.show or not Options.mark then return nil end

  local mi = mark_inline(Options.mark)
  if not mi then return nil end

  for _, block in ipairs(doc.blocks) do
    if block.t == 'Header' then
      block.content:insert(pandoc.Space())
      block.content:insert(mi)
      return doc
    end
  end

  -- fallback: no header found, insert at the top
  doc.blocks:insert(1, pandoc.Para(pandoc.Inlines({ mi })))
  return doc
end


-- # Entry point

return {
  { Meta   = process_metadata },
  { Pandoc = add_mark         },
}
