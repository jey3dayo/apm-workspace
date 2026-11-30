---
最終更新: 2025-12-17
対象: 開発者
タグ: category/documentation, audience/developer, tech/xml, tech/drawio
---

# Draw.io XML Structure Reference

このドキュメントは draw.io (.drawio.xml) ファイルの XML 構造を詳細に解説します。mxGraphModel、mxCell 要素、style 構文、geometry 計算などを含みます。

## Table of Contents

1. [Root Structure](xml-fundamentals.md#root-structure)
2. [mxGraphModel Element](xml-fundamentals.md#mxgraphmodel-element)
3. [mxCell Elements](xml-fundamentals.md#mxcell-elements)
4. [Style Syntax](xml-fundamentals.md#style-syntax)
5. [Geometry Calculations](xml-fundamentals.md#geometry-calculations)
6. [Layer Structure](xml-fundamentals.md#layer-structure)
7. [Common Shapes](xml-fundamentals.md#common-shapes)
8. [Before/After Examples](xml-examples.md#beforeafter-examples)
9. [Summary](#summary)

## Summary

### Checklist for Valid draw.io XML

- [ ] `<mxGraphModel>` に `defaultFontFamily="Helvetica"` を設定
- [ ] `page="0"` を設定 (無限キャンバス)
- [ ] 全テキスト要素に `fontFamily` を指定
- [ ] `fontSize=18` を使用 (1.5倍)
- [ ] 矢印/コネクタを最初に配置 (背面レイヤー)
- [ ] 日本語テキストに十分な width (30-40px/文字)
- [ ] 全座標を 10 の倍数に (グリッド配置)
- [ ] 背景色なし (透明)
- [ ] 矢印とラベルに 20px 以上のスペース

### Quick Reference

#### Minimum Template

```xml
<mxfile host="app.diagrams.net">
  <diagram name="Page-1" id="id1">
    <mxGraphModel page="0" defaultFontFamily="Helvetica">
      <root>
        <mxCell id="0"/>
        <mxCell id="1" parent="0"/>
        <!-- Your cells -->
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
```

#### Minimum Cell

```xml
<mxCell id="cell1" value="Text"
        style="rounded=1;html=1;fontSize=18;fontFamily=Helvetica;"
        parent="1" vertex="1">
  <mxGeometry x="100" y="100" width="120" height="60" as="geometry"/>
</mxCell>
```

このリファレンスを使用して、適切な draw.io XML 構造を理解し、ベストプラクティスに従った図を作成してください。
