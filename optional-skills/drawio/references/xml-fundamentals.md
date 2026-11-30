# Draw.io XML Fundamentals

## Root Structure

draw.io ファイルの基本構造:

```xml
<mxfile host="app.diagrams.net" modified="2025-12-17T10:00:00.000Z"
        agent="Claude Code drawio skill" version="24.0.0">
  <diagram name="Page-1" id="diagram-unique-id">
    <mxGraphModel dx="1422" dy="794" grid="1" gridSize="10"
                  guides="1" tooltips="1" connect="1" arrows="1"
                  fold="1" page="0" pageScale="1" pageWidth="827"
                  pageHeight="1169" math="0" shadow="0"
                  defaultFontFamily="Helvetica">
      <root>
        <mxCell id="0"/>
        <mxCell id="1" parent="0"/>
        <!-- Your cells go here -->
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
```

### Key Elements

- `<mxfile>`: ルートコンテナ
- `<diagram>`: 単一ページを表す
- `<mxGraphModel>`: グラフモデル(キャンバス設定)
- `<root>`: 全ての cell を含むコンテナ
- `<mxCell id="0"/>`: ルート cell (必須)
- `<mxCell id="1" parent="0"/>`: デフォルトレイヤー (必須)

## mxGraphModel Element

### Required Attributes

```xml
<mxGraphModel
  dx="1422" dy="794" grid="1" gridSize="10"
  guides="1" tooltips="1" connect="1" arrows="1" fold="1"
  page="0" pageScale="1" pageWidth="827" pageHeight="1169"
  math="0" shadow="0" defaultFontFamily="Helvetica">
</mxGraphModel>
```

- `dx`, `dy`: viewport offsets.
- `grid`, `gridSize`: enable the grid (`0` or `1`) and set its size in pixels.
- `guides`, `tooltips`, `connect`, `arrows`, `fold`: enable the corresponding editor features.
- `page`: page boundaries (`0` = hidden, `1` = shown).
- `pageScale`, `pageWidth`, `pageHeight`: page scale and dimensions (`827` × `1169` for A4).
- `math`, `shadow`: math typesetting and default shadow.
- `defaultFontFamily`: critical default font.

### Critical Settings

#### `page="0"` (推奨)

- ページ境界なし
- 無限キャンバス
- エクスポート時に必要な部分のみ含まれる

#### `defaultFontFamily="Helvetica"` (必須)

- 全要素のデフォルトフォント
- 各要素で上書き可能
- PNG/SVG エクスポート時に重要

#### `gridSize="10"` (推奨)

- 10px グリッド
- 全座標を 10 の倍数に
- 整列が容易

## mxCell Elements

### Cell Types

draw.io には 3 種類の cell があります:

1. **Vertex (図形)**: `vertex="1"`
2. **Edge (コネクタ/矢印)**: `edge="1"`
3. **Container (グループ)**: `vertex="1"` with children

### Vertex Cell (Shape)

```xml
<mxCell id="shape1"
        value="Label Text"
        style="rounded=1;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1"
        vertex="1">
  <mxGeometry x="100" y="150" width="120" height="60" as="geometry"/>
</mxCell>
```

#### Attributes

- `id`: 一意識別子 (必須)
- `value`: 表示テキスト
- `style`: スタイル文字列 (セミコロン区切り)
- `parent`: 親 cell ID (通常 "1")
- `vertex="1"`: vertex タイプ指定

### Edge Cell (Connector/Arrow)

```xml
<mxCell id="edge1"
        value="Edge Label"
        style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1"
        source="shape1"
        target="shape2"
        edge="1">
  <mxGeometry relative="1" as="geometry"/>
</mxCell>
```

#### Attributes

- `source`: 開始 cell ID
- `target`: 終了 cell ID
- `edge="1"`: edge タイプ指定
- `relative="1"`: 相対座標 (edges は通常 relative)

#### Edge Styles

- `edgeStyle=orthogonalEdgeStyle`: 直角コネクタ
- `edgeStyle=elbowEdgeStyle`: 肘コネクタ
- `edgeStyle=none`: 直線
- `edgeStyle=entityRelationEdgeStyle`: ER 図用

### Label Cell (Text Only)

```xml
<mxCell id="label1"
        value="Text Label"
        style="text;html=1;strokeColor=none;fillColor=none;align=center;verticalAlign=middle;whiteSpace=wrap;rounded=0;fontSize=18;fontFamily=Helvetica;"
        parent="1"
        vertex="1">
  <mxGeometry x="100" y="100" width="120" height="30" as="geometry"/>
</mxCell>
```

#### Key Styles

- `strokeColor=none`: 枠線なし
- `fillColor=none`: 背景色なし
- `align=center`: 水平配置
- `verticalAlign=middle`: 垂直配置

## Style Syntax

### Format

スタイルはセミコロン区切りの key=value ペア:

```
style="key1=value1;key2=value2;key3=value3;"
```

### Common Style Properties

#### Shape Styles

```css
/* Basic Shape */
rounded=1                    /* Rounded corners (0 or 1) */
whiteSpace=wrap             /* Text wrapping */
html=1                      /* HTML formatting enabled */

/* Colors */
strokeColor=#000000         /* Border color (hex) */
fillColor=#FFFFFF           /* Fill color (hex) */
fontColor=#000000           /* Text color (hex) */

/* Borders */
strokeWidth=1               /* Border width (pixels) */
dashed=0                    /* Dashed border (0 or 1) */

/* Shadows */
shadow=0                    /* Drop shadow (0 or 1) */

/* Opacity */
opacity=100                 /* 0-100 */
```

#### Text Styles

```css
/* Font Properties (CRITICAL) */
fontFamily=Helvetica        /* Font family (MUST specify) */
fontSize=18                 /* Font size (recommend 18px) */
fontColor=#000000           /* Text color */
fontStyle=0                 /* 0=normal, 1=bold, 2=italic, 4=underline */

/* Alignment */
align=center                /* left, center, right */
verticalAlign=middle        /* top, middle, bottom */

/* Spacing */
spacingLeft=4               /* Left padding */
spacingRight=4              /* Right padding */
spacingTop=2                /* Top padding */
spacingBottom=2             /* Bottom padding */
```

#### Edge Styles

```css
/* Edge Type */
edgeStyle=orthogonalEdgeStyle    /* Orthogonal routing */
edgeStyle=elbowEdgeStyle         /* Elbow routing */
edgeStyle=entityRelationEdgeStyle /* ER diagram */

/* Edge Appearance */
rounded=0                   /* Rounded corners */
orthogonalLoop=1            /* Orthogonal loop */
jettySize=auto              /* Jetty size */

/* Arrows */
endArrow=classic            /* End arrow type */
startArrow=none             /* Start arrow type */
endFill=1                   /* Fill end arrow */

/* Line Style */
dashed=0                    /* Dashed line */
strokeWidth=1               /* Line width */
```

### Arrow Types

```css
/* Common Arrow Types */
endArrow=classic            /* →  Classic arrow */
endArrow=open               /* ⊳  Open arrow */
endArrow=block              /* ▶  Block arrow */
endArrow=oval               /* ●  Oval (circle) */
endArrow=diamond            /* ◆  Diamond */
endArrow=none               /* No arrow */

/* Filled or Open */
endFill=1                   /* Filled arrow */
endFill=0                   /* Open arrow */
```

## Geometry Calculations

### Absolute Positioning

```xml
<mxGeometry x="100" y="150" width="120" height="60" as="geometry"/>
```

#### Properties

- `x`: X coordinate (pixels from left)
- `y`: Y coordinate (pixels from top)
- `width`: Width (pixels)
- `height`: Height (pixels)

#### Grid Alignment (推奨)

```javascript
// All values should be multiples of 10
x = Math.round(x / 10) * 10;
y = Math.round(y / 10) * 10;
width = Math.round(width / 10) * 10;
height = Math.round(height / 10) * 10;
```

### Width Calculation for Text

#### 日本語テキスト

```javascript
// 1文字あたり 30-40px
const chars = text.length;
const width = chars * 35 + 10; // +10px margin
```

#### 英語テキスト

```javascript
// 1文字あたり 8-10px
const chars = text.length;
const width = chars * 9 + 10; // +10px margin
```

#### Example

```xml
<!-- "テストユーザー" = 7 chars -->
<!-- width = 7 × 35 + 10 = 255px -->
<mxCell value="テストユーザー" ...>
  <mxGeometry x="100" y="100" width="255" height="30" as="geometry"/>
</mxCell>
```

### Relative Positioning (Edges)

```xml
<mxGeometry relative="1" as="geometry">
  <mxPoint x="0" y="0" as="sourcePoint"/>
  <mxPoint x="100" y="0" as="targetPoint"/>
  <Array as="points">
    <mxPoint x="50" y="-50"/>
    <mxPoint x="50" y="50"/>
  </Array>
</mxGeometry>
```

#### Properties

- `relative="1"`: 相対座標モード
- `sourcePoint`: 開始点 (source cell からの相対)
- `targetPoint`: 終了点 (target cell からの相対)
- `points`: 中間点の配列

## Layer Structure

### Layer Ordering (重要)

XMLの記述順序 = レンダリング順序 (z-index):

```xml
<root>
  <mxCell id="0"/>
  <mxCell id="1" parent="0"/>

  <!-- Layer 1: Arrows/Connectors (最背面) -->
  <mxCell id="arrow1" ... edge="1"/>
  <mxCell id="arrow2" ... edge="1"/>

  <!-- Layer 2: Labels (中間) -->
  <mxCell id="label1" ... vertex="1"/>
  <mxCell id="label2" ... vertex="1"/>

  <!-- Layer 3: Shapes (最前面) -->
  <mxCell id="shape1" ... vertex="1"/>
  <mxCell id="shape2" ... vertex="1"/>
</root>
```

#### Rule

1. 最初に記述 → 最背面にレンダリング
2. 最後に記述 → 最前面にレンダリング

#### Best Practice

- 矢印を最初に配置 (背面)
- ラベルを中間に配置
- 図形を最後に配置 (前面)

## Common Shapes

### Rectangle (Process Box)

```xml
<mxCell id="rect1" value="Process"
        style="rounded=0;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="120" height="60" as="geometry"/>
</mxCell>
```

### Rounded Rectangle

```xml
<mxCell id="roundRect1" value="Start/End"
        style="rounded=1;whiteSpace=wrap;html=1;arcSize=50;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="120" height="60" as="geometry"/>
</mxCell>
```

**arcSize:** 角の丸み (0-50, 50=完全な円)

### Diamond (Decision)

```xml
<mxCell id="diamond1" value="Decision?"
        style="rhombus;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="80" y="100" width="160" height="80" as="geometry"/>
</mxCell>
```

### Ellipse/Circle

```xml
<mxCell id="ellipse1" value="Circle"
        style="ellipse;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="120" height="120" as="geometry"/>
</mxCell>
```

### Parallelogram (Input/Output)

```xml
<mxCell id="parallel1" value="Input/Output"
        style="shape=parallelogram;perimeter=parallelogramPerimeter;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="140" height="60" as="geometry"/>
</mxCell>
```

### Cylinder (Database)

```xml
<mxCell id="cylinder1" value="Database"
        style="shape=cylinder3;whiteSpace=wrap;html=1;boundedLbl=1;backgroundOutline=1;size=15;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="80" height="100" as="geometry"/>
</mxCell>
```

### Cloud

```xml
<mxCell id="cloud1" value="Cloud"
        style="ellipse;shape=cloud;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="150" height="100" as="geometry"/>
</mxCell>
```
