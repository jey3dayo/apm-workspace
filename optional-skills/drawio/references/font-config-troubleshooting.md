---
最終更新: 2025-12-17
対象: 開発者
タグ: category/documentation, audience/developer, tech/typography, tech/drawio
---

# Draw.io Font Troubleshooting Reference

## PNG/SVG Export Issues

### Common Issue: Font Not Applied

#### Symptom

- draw.io アプリ内では正しいフォントで表示
- PNG/SVG エクスポート後、異なるフォントになる

#### Cause

```xml
<!-- defaultFontFamily はあるが... -->
<mxGraphModel defaultFontFamily="Helvetica">
  <!-- Element-level fontFamily がない! -->
  <mxCell value="Text" style="text;html=1;fontSize=18;" .../>
</mxGraphModel>
```

#### Solution

```xml
<mxGraphModel defaultFontFamily="Helvetica">
  <!-- Element-level fontFamily を追加 -->
  <mxCell value="Text" style="text;html=1;fontSize=18;fontFamily=Helvetica;" .../>
</mxGraphModel>
```

### Verification Method

#### Step 1: Check XML

```bash
# Count fontFamily occurrences
grep -o 'fontFamily=' diagram.drawio.xml | wc -l

# Count text elements (approximate)
grep -o 'value="[^"]*"' diagram.drawio.xml | wc -l
```

#### 両方の数が一致するか近い値であるべき

#### Step 2: Export Test

1. Open diagram in draw.io
2. Export as PNG (File > Export as > PNG)
3. Open exported PNG
4. Verify font appearance

#### Step 3: Compare

- アプリ内表示と PNG を比較
- フォントが同じか確認

### Edge Case: Font Substitution

一部の環境では指定フォントが利用できず、代替フォントが使用される:

#### Solution: Test on target platform

```bash
# macOS
open diagram.drawio.xml  # draw.io desktop app

# Export PNG
# Verify on production environment
```

## Troubleshooting

### Issue 1: Japanese Text Appears in Wrong Font

#### Cause

- fontFamily 未指定
- フォールバックチェーン不足

#### Solution

```xml
<!-- Before -->
<mxCell value="日本語" style="text;html=1;fontSize=18;" .../>

<!-- After -->
<mxCell value="日本語" style="text;html=1;fontSize=18;fontFamily=Helvetica;" .../>
```

### Issue 2: Font Changes After Export

#### Cause

- Element-level fontFamily が欠けている

#### Solution

```bash
# Find all text elements without fontFamily
grep -E 'value="[^"]*"' diagram.drawio.xml | grep -v 'fontFamily='

# Add fontFamily to each
```

### Issue 3: Text Width Incorrect for Japanese

#### Cause

- 日本語は英語より幅が広い (30-40px/char vs 8-10px/char)

#### Solution

```xml
<!-- Calculate width: chars × 35px + 10px margin -->
<mxCell value="テストユーザー"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <!-- 7 chars × 35px + 10px = 255px -->
  <mxGeometry x="100" y="100" width="255" height="30" as="geometry"/>
</mxCell>
```

### Issue 4: Bold/Italic Not Working

#### Cause

- fontStyle 未指定

#### Solution

```xml
<!-- Bold -->
<mxCell value="Bold Text"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;fontStyle=1;" .../>

<!-- Italic -->
<mxCell value="Italic Text"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;fontStyle=2;" .../>

<!-- Bold + Italic -->
<mxCell value="Bold Italic"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;fontStyle=3;" .../>
```

### Issue 5: Font Too Small in Presentation

#### Cause

- fontSize=12 (標準) は小さすぎる

#### Solution

```xml
<!-- Use 18px (1.5×) -->
<mxCell value="Text"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;" .../>
```

## Best Practices

### ✅ DO

#### 1. Always Specify fontFamily at Element Level

```xml
<mxCell value="Text" style="...; fontFamily=Helvetica; ..." .../>
```

#### 2. Use 18px Font Size

```xml
style="fontSize=18;fontFamily=Helvetica;"
```

#### 3. Set defaultFontFamily at Model Level (as backup)

```xml
<mxGraphModel defaultFontFamily="Helvetica" ...>
```

#### 4. Use Helvetica for Cross-Platform Compatibility

```xml
style="fontFamily=Helvetica;"
```

#### 5. Calculate Correct Width for Japanese Text

```javascript
width = charCount * 35 + 10; // 30-40px per char + margin
```

#### 6. Verify fontFamily in All Text Elements

```bash
grep -c 'fontFamily=' diagram.drawio.xml
# Should match text element count
```

### ❌ DON'T

#### 1. Don't Rely on defaultFontFamily Alone

```xml
<!-- ❌ BAD -->
<mxGraphModel defaultFontFamily="Helvetica">
  <mxCell value="Text" style="text;html=1;fontSize=18;" .../>
</mxGraphModel>
```

#### 2. Don't Use fontSize=12 (Too Small)

```xml
<!-- ❌ BAD -->
style="fontSize=12;fontFamily=Helvetica;"
```

#### 3. Don't Forget fontFamily in Any Text Element

```xml
<!-- ❌ BAD -->
<mxCell value="Label" style="text;html=1;fontSize=18;" .../>
```

#### 4. Don't Use Platform-Specific Fonts Without Fallback

```xml
<!-- ❌ BAD (macOS only) -->
style="fontFamily=Hiragino Sans;"

<!-- ✅ GOOD (with fallback) -->
style="fontFamily=Hiragino Sans,Arial,sans-serif;"
```

#### 5. Don't Underestimate Japanese Text Width

```xml
<!-- ❌ BAD (width=100 for 7 chars) -->
<mxCell value="テストユーザー" ...>
  <mxGeometry ... width="100" .../>
</mxCell>

<!-- ✅ GOOD (width=255 for 7 chars) -->
<mxCell value="テストユーザー" ...>
  <mxGeometry ... width="255" .../>
</mxCell>
```
