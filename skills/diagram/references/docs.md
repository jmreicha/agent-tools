# Diagrams in docs

## When to suggest one

When editing a doc, suggest a diagram if the text makes the reader hold a picture in their head:

- 3+ connected components
- an order that matters
- a boundary
- a flow already explained in 2+ paragraphs

Skip it for a single component, a list the text already covers, or anything that changes faster than anyone updates a picture.
Suggest first, and draw only on a yes. Design docs are the exception: draw diagrams without asking, one per section that needs one. Place one diagram per section, under the paragraph that introduces it.

## Embedding

- **Repo markdown:** run `drawio -x -e --optimize-svg -f svg -o name.drawio.svg name.drawio`, then reference it with `![<one sentence on what it shows>](name.drawio.svg)`. GitHub renders it, and draw.io still edits it.
  - `--optimize-svg` drops the picture copy of each label, which cut one icon-heavy export from 1.6 MB to 0.5 MB. Leave it out when the SVG must open in Office or Inkscape, because they show no text without it.
  - Look at the exported SVG too, not only the PNG render, because a logo can show in one and be blank in the other. On macOS: `qlmanage -t -s 1400 -o <dir> name.drawio.svg`. It crops wide pages, so check the logos, not the layout.
- **Confluence (draw.io app):** uploading a new attachment version does not update the page, because each macro is pinned to its `revision`/`contentVer`. Repoint it: open the diagram in the editor and save, or update those params through the API. Then confirm the page shows the new version.
- **Two-page files:** embed the Brief page (`-p 1` on export, or the page picker in the Confluence macro) and link to the `.drawio` file for Full.
- **Anything else:** export a PNG or SVG.
- **Always:** add a one line caption, plus alt text wherever the format supports it.
