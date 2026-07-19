FILTER = ../draft-mark.lua
INPUTS = $(wildcard *.md)

OUTDIR       = output
PDFS_LATEX   = $(INPUTS:.md=-latex.pdf)
PDFS_CONTEXT = $(INPUTS:.md=-context.pdf)
PDFS_TYPST   = $(INPUTS:.md=-typst.pdf)
HTMLS        = $(INPUTS:.md=.html)

.PHONY: all pdf-latex pdf-context pdf-typst html clean

all: html
	-$(MAKE) pdf-latex
	-$(MAKE) pdf-context
	-$(MAKE) pdf-typst

pdf-latex:   $(addprefix $(OUTDIR)/,$(PDFS_LATEX))
pdf-context: $(addprefix $(OUTDIR)/,$(PDFS_CONTEXT))
pdf-typst:   $(addprefix $(OUTDIR)/,$(PDFS_TYPST))
html:        $(addprefix $(OUTDIR)/,$(HTMLS))

$(OUTDIR):
	mkdir -p $(OUTDIR)

$(OUTDIR)/%-latex.pdf: %.md | $(OUTDIR)
	pandoc --lua-filter=$(FILTER) \
	  --pdf-engine=lualatex \
	  --include-in-header=styles/draft-mark-preamble.tex \
	  -o $@ $<

$(OUTDIR)/%-context.pdf: %.md | $(OUTDIR)
	pandoc --lua-filter=$(FILTER) \
	  --pdf-engine=context \
	  --include-in-header=styles/draft-mark.ctx \
	  -o $@ $<

$(OUTDIR)/%-typst.pdf: %.md | $(OUTDIR)
	pandoc --lua-filter=$(FILTER) \
	  --pdf-engine=typst \
	  --include-in-header=styles/draft-mark.typ \
	  -o $@ $<

$(OUTDIR)/%.html: %.md | $(OUTDIR)
	pandoc --lua-filter=$(FILTER) \
	  --standalone \
	  --embed-resources \
	  --css=styles/draft-mark.css \
	  -o $@ $<

clean:
	rm -rf $(OUTDIR)
