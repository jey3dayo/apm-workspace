# Draw.io XML Before/After Examples

## Before/After Examples

### Example 1: Missing fontFamily

❌ **Before (Bad):**

```xml
<mxCell id="text1" value="テキスト"
        style="text;html=1;fontSize=18;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="100" height="30" as="geometry"/>
</mxCell>
```

**Problem:** fontFamily が指定されていない → PNG エクスポート時にフォントが崩れる

✅ **After (Good):**

```xml
<mxCell id="text1" value="テキスト"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="105" height="30" as="geometry"/>
</mxCell>
```

**Fixed:** fontFamily=Helvetica を追加、width も調整 (3文字 × 35px)

### Example 2: Wrong Layer Order

❌ **Before (Bad):**

```xml
<root>
  <mxCell id="0"/>
  <mxCell id="1" parent="0"/>

  <!-- Shapes first -->
  <mxCell id="shape1" value="A" ... vertex="1">
    <mxGeometry x="100" y="100" width="80" height="60" as="geometry"/>
  </mxCell>
  <mxCell id="shape2" value="B" ... vertex="1">
    <mxGeometry x="300" y="100" width="80" height="60" as="geometry"/>
  </mxCell>

  <!-- Arrow last -->
  <mxCell id="arrow1" ... source="shape1" target="shape2" edge="1">
    <mxGeometry relative="1" as="geometry"/>
  </mxCell>
</root>
```

**Problem:** 矢印が図形の後 → 矢印が前面にレンダリングされる

✅ **After (Good):**

```xml
<root>
  <mxCell id="0"/>
  <mxCell id="1" parent="0"/>

  <!-- Arrow first (background) -->
  <mxCell id="arrow1" ... source="shape1" target="shape2" edge="1">
    <mxGeometry relative="1" as="geometry"/>
  </mxCell>

  <!-- Shapes last (foreground) -->
  <mxCell id="shape1" value="A" ... vertex="1">
    <mxGeometry x="100" y="100" width="80" height="60" as="geometry"/>
  </mxCell>
  <mxCell id="shape2" value="B" ... vertex="1">
    <mxGeometry x="300" y="100" width="80" height="60" as="geometry"/>
  </mxCell>
</root>
```

**Fixed:** 矢印を最初に配置 → 背面にレンダリング

### Example 3: Insufficient Width for Japanese

❌ **Before (Bad):**

```xml
<mxCell id="text1" value="テストユーザー"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="100" height="30" as="geometry"/>
</mxCell>
```

**Problem:** width=100 が不足 (7文字 × 35px = 245px必要) → テキストが折り返される

✅ **After (Good):**

```xml
<mxCell id="text1" value="テストユーザー"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="255" height="30" as="geometry"/>
</mxCell>
```

**Fixed:** width=255 (7文字 × 35px + 10px margin)

### Example 4: Missing page="0"

❌ **Before (Bad):**

```xml
<mxGraphModel dx="1422" dy="794" grid="1" gridSize="10"
              page="1" pageWidth="827" pageHeight="1169"
              defaultFontFamily="Helvetica">
```

**Problem:** page="1" → ページ境界が表示される、エクスポート時にページサイズに制限される

✅ **After (Good):**

```xml
<mxGraphModel dx="1422" dy="794" grid="1" gridSize="10"
              page="0" pageWidth="827" pageHeight="1169"
              defaultFontFamily="Helvetica">
```

**Fixed:** page="0" → 無限キャンバス、必要な部分のみエクスポート

### Example 5: Wrong Font Size

❌ **Before (Bad):**

```xml
<mxCell id="text1" value="Label"
        style="text;html=1;fontSize=12;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="80" height="25" as="geometry"/>
</mxCell>
```

**Problem:** fontSize=12 (標準) → 小さくて読みにくい

✅ **After (Good):**

```xml
<mxCell id="text1" value="Label"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="80" height="30" as="geometry"/>
</mxCell>
```

**Fixed:** fontSize=18 (1.5倍) → 読みやすさ向上、height も調整

### Example 6: Background / Container Fill

❌ **Before (Bad):**

```xml
<mxCell id="vpc" value="VPC"
        style="rounded=1;whiteSpace=wrap;html=1;fillColor=#FFFFFF;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="400" height="300" as="geometry"/>
</mxCell>
```

**Problem:** コンテナ（VPC / subnet など）に白い fillColor → 背景が固定され、中の図形や矢印を隠す。fillColor を削除するだけではデフォルトスタイルの塗りが継承されることがある。

✅ **After (Good):**

```xml
<mxCell id="vpc" value="VPC"
        style="rounded=1;whiteSpace=wrap;html=1;fillColor=none;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="400" height="300" as="geometry"/>
</mxCell>
```

**Fixed:** コンテナとテキストは `fillColor=none` を明示。キャンバス背景は mxGraphModel に `background` を設定しないことで透明にする。サービス図形の識別用の塗りは使ってよい。

### Example 7: Grid Misalignment

❌ **Before (Bad):**

```xml
<mxCell id="shape1" value="Box"
        style="rounded=1;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="105" y="147" width="123" height="58" as="geometry"/>
</mxCell>
```

**Problem:** 座標が 10 の倍数でない → グリッド配置がずれる

✅ **After (Good):**

```xml
<mxCell id="shape1" value="Box"
        style="rounded=1;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="110" y="150" width="120" height="60" as="geometry"/>
</mxCell>
```

**Fixed:** 全座標を 10 の倍数に丸める

### Example 8: Arrow Label Spacing

❌ **Before (Bad):**

```xml
<!-- Arrow at y=100 -->
<mxCell id="arrow1" ... edge="1">
  <mxGeometry relative="1" as="geometry"/>
</mxCell>

<!-- Label at y=105 (only 5px away) -->
<mxCell id="label1" value="Label"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="150" y="105" width="80" height="30" as="geometry"/>
</mxCell>
```

**Problem:** 矢印とラベルが近すぎる (5px) → 重なって見にくい

✅ **After (Good):**

```xml
<!-- Arrow at y=100 -->
<mxCell id="arrow1" ... edge="1">
  <mxGeometry relative="1" as="geometry"/>
</mxCell>

<!-- Label at y=125 (25px away) -->
<mxCell id="label1" value="Label"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="150" y="125" width="80" height="30" as="geometry"/>
</mxCell>
```

**Fixed:** 25px のスペース確保 (推奨: ≥20px)

### Example 9: No defaultFontFamily

❌ **Before (Bad):**

```xml
<mxGraphModel dx="1422" dy="794" grid="1" gridSize="10"
              page="0">
  <root>
    <mxCell id="0"/>
    <mxCell id="1" parent="0"/>
    <mxCell id="text1" value="Text" style="text;html=1;fontSize=18;fontFamily=Helvetica;" .../>
  </root>
</mxGraphModel>
```

**Problem:** defaultFontFamily が未指定 → 一部の環境でフォントが不安定

✅ **After (Good):**

```xml
<mxGraphModel dx="1422" dy="794" grid="1" gridSize="10"
              page="0" defaultFontFamily="Helvetica">
  <root>
    <mxCell id="0"/>
    <mxCell id="1" parent="0"/>
    <mxCell id="text1" value="Text" style="text;html=1;fontSize=18;fontFamily=Helvetica;" .../>
  </root>
</mxGraphModel>
```

**Fixed:** defaultFontFamily="Helvetica" を追加

### Example 10: Complete Minimal Diagram

✅ **Complete Example (Best Practice):**

```xml
<mxfile host="app.diagrams.net" modified="2025-12-17T10:00:00.000Z"
        agent="Claude Code drawio skill" version="24.0.0">
  <diagram name="Page-1" id="diagram1">
    <mxGraphModel dx="1422" dy="794" grid="1" gridSize="10"
                  guides="1" tooltips="1" connect="1" arrows="1"
                  fold="1" page="0" pageScale="1"
                  defaultFontFamily="Helvetica">
      <root>
        <mxCell id="0"/>
        <mxCell id="1" parent="0"/>

        <!-- Layer 1: Arrow (背面) -->
        <mxCell id="arrow1" value=""
                style="edgeStyle=orthogonalEdgeStyle;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;"
                parent="1" source="shape1" target="shape2" edge="1">
          <mxGeometry relative="1" as="geometry"/>
        </mxCell>

        <!-- Layer 2: Label -->
        <mxCell id="label1" value="Process Flow"
                style="text;html=1;strokeColor=none;fillColor=none;align=center;verticalAlign=middle;whiteSpace=wrap;rounded=0;fontSize=18;fontFamily=Helvetica;"
                parent="1" vertex="1">
          <mxGeometry x="120" y="125" width="140" height="30" as="geometry"/>
        </mxCell>

        <!-- Layer 3: Shapes (前面) -->
        <mxCell id="shape1" value="Start"
                style="rounded=1;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
                parent="1" vertex="1">
          <mxGeometry x="100" y="100" width="120" height="60" as="geometry"/>
        </mxCell>

        <mxCell id="shape2" value="End"
                style="rounded=1;whiteSpace=wrap;html=1;fontSize=18;fontFamily=Helvetica;"
                parent="1" vertex="1">
          <mxGeometry x="300" y="100" width="120" height="60" as="geometry"/>
        </mxCell>
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
```

#### Features

- ✅ defaultFontFamily="Helvetica"
- ✅ page="0" (無限キャンバス)
- ✅ 全テキストに fontFamily 指定
- ✅ fontSize=18 (1.5倍)
- ✅ 矢印が最初 (背面)
- ✅ グリッド配置 (10px単位)
- ✅ 透明背景
