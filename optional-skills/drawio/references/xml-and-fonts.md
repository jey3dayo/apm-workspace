# Draw.io XML & Font Reference

## Minimal Skeleton

```xml
<mxfile host="app.diagrams.net">
  <diagram id="diagram-1" name="Page-1">
    <mxGraphModel dx="1422" dy="794" grid="1" gridSize="10" guides="1" tooltips="1" connect="1" arrows="1" fold="1" page="0" math="0" shadow="0" defaultFontFamily="Helvetica">
      <root>
        <mxCell id="0" />
        <mxCell id="1" parent="0" />
        <!-- 1. Arrows (edge="1") first so they render behind shapes -->
        <!-- 2. Containers & shapes (vertex="1") -->
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
```

- Every `<mxCell>` needs a unique `id` (never reuse `0` or `1`); child cells use `parent="<container-id>"` with coordinates relative to the container.
- Escape XML entities in `value` (`&amp;`, `&lt;`, `&gt;`, `&quot;`, `&#xa;` for newlines).

## Common Styles

- **Box / Process**: `rounded=1;whiteSpace=wrap;html=1;fontFamily=Helvetica;fontSize=18;`
- **Decision (Diamond)**: `rhombus;whiteSpace=wrap;html=1;fontFamily=Helvetica;fontSize=18;`
- **Container / Group**: `rounded=1;whiteSpace=wrap;html=1;fillColor=none;dashed=1;verticalAlign=top;fontFamily=Helvetica;fontSize=18;`
- **Database**: `shape=cylinder3;whiteSpace=wrap;html=1;boundedLbl=1;size=15;fontFamily=Helvetica;fontSize=18;`
- **Orthogonal Edge**: `edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;endArrow=classic;fontFamily=Helvetica;fontSize=14;`
- **AWS icons**: use `shape=mxgraph.aws4.*` (see `assets/templates/aws-basic.drawio.xml`).

## Font Troubleshooting

- **Missing / fallback font on PNG/SVG export**: `defaultFontFamily` is not applied by headless/web export — ensure `fontFamily=Helvetica;` (or target font) appears in every text cell's `style`.
- **Clipped Japanese text**: widen boxes to `charCount × 35 + 10` and enable `whiteSpace=wrap;html=1;`.
- **Overlapping arrows and labels**: move `<mxCell edge="1">` elements above vertices in `<root>`, use `edgeStyle=orthogonalEdgeStyle`, and keep ≥20px margin around labels.
