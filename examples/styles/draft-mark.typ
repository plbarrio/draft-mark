// draft-mark.typ — Typst styles for the draft-mark demo

#set text(font: ("Baskervville", "TeX Gyre Pagella", "Libertinus Serif"), size: 11pt)
#set page(paper: "a5", margin: (top: 2cm, bottom: 2cm, left: 2.5cm, right: 2.5cm))

// DraftMark — overlay, top right, no layout impact
#let DraftMark(body) = {
  place(right + top,
    text(fill: gray, size: 0.9em, body)
  )
}
