---
最終更新: 2025-12-17
対象: 開発者
タグ: category/documentation, audience/developer, tech/typography, tech/drawio
---

# Draw.io Font Setup Reference

## Font Hierarchy

draw.io のフォント設定には2つのレベルがあります:

### Level 1: Model-Level Default (mxGraphModel)

```xml
<mxGraphModel ... defaultFontFamily="Helvetica">
```

#### Purpose

- 全要素のデフォルトフォントを設定
- アプリ内プレビューで使用される
- **注意:** PNG/SVG エクスポート時には不十分

#### Limitation

- PNG/SVG エクスポート時、このレベルだけではフォントが適用されない
- 各要素に明示的な fontFamily 指定が必須

### Level 2: Element-Level Override (mxCell style)

```xml
<mxCell ... style="...; fontFamily=Helvetica; fontSize=18; ..." />
```

#### Purpose

- 各テキスト要素に明示的にフォントを指定
- PNG/SVG エクスポート時に正しくレンダリングされる
- **必須:** 全テキスト要素に指定

## Critical Requirement

### The Golden Rule

> **全テキスト要素に明示的な `fontFamily` を指定すること**

これは PNG/SVG エクスポート時に正しいフォントでレンダリングするための**絶対条件**です。

### Why It Matters

draw.io のエクスポート機能は以下の順序でフォントを解決します:

1. **Element-level fontFamily** (mxCell style 内)
2. ~~Model-level defaultFontFamily~~ (エクスポート時は無視される)
3. System default (環境依存、予測不可能)

#### Result

- ✅ Element-level fontFamily あり → 指定フォントでレンダリング
- ❌ Element-level fontFamily なし → システムデフォルト (環境依存)

### Bad Example (Common Mistake)

```xml
<!-- ❌ BAD: model-level のみ -->
<mxGraphModel defaultFontFamily="Helvetica">
  <root>
    <mxCell id="0"/>
    <mxCell id="1" parent="0"/>

    <!-- fontFamily がない! -->
    <mxCell id="text1" value="テキスト"
            style="text;html=1;fontSize=18;"
            parent="1" vertex="1">
      <mxGeometry x="100" y="100" width="105" height="30" as="geometry"/>
    </mxCell>
  </root>
</mxGraphModel>
```

#### Problem

- アプリ内では Helvetica でプレビューされる (defaultFontFamily が効く)
- PNG エクスポートすると異なるフォントになる (環境依存)

### Good Example (Correct)

```xml
<!-- ✅ GOOD: 両方指定 -->
<mxGraphModel defaultFontFamily="Helvetica">
  <root>
    <mxCell id="0"/>
    <mxCell id="1" parent="0"/>

    <!-- fontFamily を明示! -->
    <mxCell id="text1" value="テキスト"
            style="text;html=1;fontSize=18;fontFamily=Helvetica;"
            parent="1" vertex="1">
      <mxGeometry x="100" y="100" width="105" height="30" as="geometry"/>
    </mxCell>
  </root>
</mxGraphModel>
```

#### Result

- アプリ内: Helvetica (defaultFontFamily)
- PNG エクスポート: Helvetica (element fontFamily)
- 一貫性が保たれる ✓

## Font Size Strategy

### The 1.5× Rule

標準フォントサイズ (12px) の 1.5倍 = **18px** を推奨します。

#### Rationale

- より読みやすい
- プレゼンテーション/ドキュメントに適した大きさ
- 小さい画面でも視認性が高い

### Size Hierarchy

```
Title:      24px (18px × 1.33)
Heading:    20px (18px × 1.11)
Body:       18px (標準)
Caption:    14px (18px × 0.78)
```

### Example

```xml
<!-- Title -->
<mxCell value="System Architecture"
        style="text;html=1;fontSize=24;fontFamily=Helvetica;fontStyle=1;"
        .../>

<!-- Body Text -->
<mxCell value="Application Server"
        style="text;html=1;fontSize=18;fontFamily=Helvetica;"
        .../>

<!-- Caption -->
<mxCell value="*Source: project documentation"
        style="text;html=1;fontSize=14;fontFamily=Helvetica;fontStyle=2;"
        .../>
```

### fontStyle Values

```css
fontStyle=0   /* Normal */
fontStyle=1   /* Bold */
fontStyle=2   /* Italic */
fontStyle=3   /* Bold + Italic */
fontStyle=4   /* Underline */
fontStyle=5   /* Bold + Underline */
```

## Multi-Language Support

### Japanese + English

日本語と英語が混在する場合、以下のフォントを推奨:

#### Option 1: Helvetica (推奨)

```xml
style="fontFamily=Helvetica;fontSize=18;"
```

#### Pros

- クロスプラットフォーム対応
- 日本語・英語両方に対応
- draw.io のデフォルト

#### Cons

- 日本語の美しさは Hiragino Sans に劣る

#### Option 2: Hiragino Sans (macOS)

```xml
style="fontFamily=Hiragino Sans;fontSize=18;"
```

#### Pros

- 日本語が美しい
- macOS 標準

#### Cons

- macOS 専用 (Windows/Linux では代替フォント)

#### Option 3: Noto Sans JP (Web)

```xml
style="fontFamily=Noto Sans JP;fontSize=18;"
```

#### Pros

- 日本語専用フォント
- Web フォントとして利用可能

#### Cons

- ローカル環境にインストールが必要
- ファイルサイズが大きい

### Recommendation

**Helvetica を推奨** (理由: クロスプラットフォーム対応、安定性)

## Fallback Font Chains

### Concept

複数のフォントをカンマ区切りで指定し、フォールバックチェーンを構築:

```xml
style="fontFamily=Hiragino Sans,Arial,sans-serif;fontSize=18;"
```

#### Resolution Order

1. Hiragino Sans (available on macOS)
2. Arial (available on Windows/macOS)
3. sans-serif (system default sans-serif)

### Common Chains

#### For Japanese

```xml
<!-- macOS優先 -->
style="fontFamily=Hiragino Sans,Arial,sans-serif;"

<!-- Windows優先 -->
style="fontFamily=Meiryo,Arial,sans-serif;"

<!-- Web フォント -->
style="fontFamily=Noto Sans JP,Helvetica,sans-serif;"
```

#### For English

```xml
<!-- Sans-serif -->
style="fontFamily=Helvetica,Arial,sans-serif;"

<!-- Serif -->
style="fontFamily=Times New Roman,serif;"

<!-- Monospace (code) -->
style="fontFamily=Courier New,monospace;"
```

### When to Use Fallbacks

#### Use

- マルチプラットフォーム対応が必要
- 特定フォントが利用できない環境を考慮
- チーム内で異なる OS を使用

#### Don't Use

- シンプルさを優先する場合
- Helvetica だけで十分な場合
- トークン数を節約したい場合
