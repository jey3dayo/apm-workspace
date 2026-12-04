---
name: drawio
description: Create professional draw.io diagrams (AWS architecture, flowcharts, sequence diagrams, ER diagrams) with proper XML structure, font configuration, and layout best practices. Trigger when users mention "draw.io", "diagram creation", "architecture diagram", work with .drawio or .drawio.xml files, or request technical diagrams for documentation purposes.
---

# Draw.io Diagram Creation

Generate `.drawio.xml` diagrams (AWS architecture, flowcharts, sequence, ER) with export-safe fonts and clean layout.

## Workflow

1. Identify diagram type (AWS / Flowchart / Sequence / ER) and load `assets/templates/aws-basic.drawio.xml` for AWS (for production AWS, draw ≥2 AZs for ALB/Aurora) or the minimal XML skeleton in `references/xml-and-fonts.md`.
2. Build XML following the critical rules below and `references/xml-and-fonts.md`.
3. Validate XML structure, element-level `fontFamily`, layer order (arrows → labels → shapes), grid alignment, and transparent background before outputting.
4. Provide complete XML, usage notes (open in draw.io desktop or https://app.diagrams.net/, export PNG scale 2.0), and validation checklist.

## Critical Requirements

- **Element-level font (CRITICAL)**: set `defaultFontFamily="Helvetica"` on `<mxGraphModel>` _and_ explicit `fontFamily=Helvetica;` on **every** text `<mxCell>` `style` — PNG/SVG export ignores model-level defaults alone.
- **Font sizes**: standard `18`, title `24`, caption `14`.
- **Layering**: emit arrows/edges _before_ labels and shapes in XML so connectors sit in the background layer.
- **Spacing & Grid**: ≥20px between arrows and labels; align all `x`/`y`/`width`/`height` to multiples of 10; Japanese text width ≈ `charCount × 35 + 10` (30–40px/char).
- **Canvas**: `page="0"` (infinite canvas) and transparent background (omit `background` on `<mxGraphModel>`; use `fillColor=none` on containers/text).

## Resources

- `assets/templates/aws-basic.drawio.xml` — AWS starter template (VPC, ALB, ECS, RDS, CloudWatch)
- `references/xml-and-fonts.md` — minimal XML skeleton, common shape/edge styles, and font troubleshooting
