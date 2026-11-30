---
最終更新: 2025-12-17
対象: 開発者
タグ: category/documentation, audience/developer, tech/typography, tech/drawio
---

# Draw.io Font Configuration Reference

このドキュメントは draw.io ダイアグラムにおけるフォント設定とタイポグラフィ管理の完全ガイドです。PNG/SVG エクスポート時のフォントレンダリング問題を解決するための重要な情報を含みます。

## Table of Contents

1. [Font Hierarchy](font-settings.md#font-hierarchy)
2. [Critical Requirement](font-settings.md#critical-requirement)
3. [Font Size Strategy](font-settings.md#font-size-strategy)
4. [Multi-Language Support](font-settings.md#multi-language-support)
5. [Fallback Font Chains](font-settings.md#fallback-font-chains)
6. [PNG/SVG Export Issues](font-export-troubleshooting.md#pngsvg-export-issues)
7. [Troubleshooting](font-export-troubleshooting.md#troubleshooting)
8. [Best Practices](font-export-troubleshooting.md#best-practices)
9. [Summary](#summary)

## Summary

### Critical Checklist

- [ ] `<mxGraphModel defaultFontFamily="Helvetica">` を設定
- [ ] **全**テキスト要素に `fontFamily=Helvetica` を指定
- [ ] `fontSize=18` を使用 (1.5倍)
- [ ] 日本語テキストに十分な width (30-40px/char)
- [ ] PNG エクスポート後、フォントを確認

### Quick Reference

#### Minimum Style for Text

```xml
style="text;html=1;fontSize=18;fontFamily=Helvetica;"
```

#### With Alignment

```xml
style="text;html=1;fontSize=18;fontFamily=Helvetica;align=center;verticalAlign=middle;"
```

#### With Bold

```xml
style="text;html=1;fontSize=18;fontFamily=Helvetica;fontStyle=1;"
```

### Recommended Font

#### Primary: Helvetica

- クロスプラットフォーム対応
- 安定性が高い
- 日本語・英語両方に対応

#### Alternative: Hiragino Sans (macOS), Meiryo (Windows)

- より美しい日本語
- フォールバックチェーン必須

### Key Takeaway

> **PNG/SVG エクスポート時に正しいフォントでレンダリングするには、全テキスト要素に明示的な `fontFamily` 指定が必須です。**

このルールを守ることで、アプリ内プレビューとエクスポート後の見た目が一致し、一貫性のある高品質なダイアグラムを作成できます。
