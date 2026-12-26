// 印刷版中文书刊排版示例（对应 learning/print.md）
//
// 预览：typst compile cookbook/print1.typ print1.pdf
//       typst compile cookbook/print1.typ "preview-{p}.png" --format png
//
// 本示例演示 print.md 中的要点：
//   1. 所有颜色统一用 cmyk() 定义；正文用单色黑 K100，大色块用复黑并控制总墨量
//   2. 页面：大 32 开成品尺寸 + 3mm 出血 + inside/outside 镜像装订边
//   3. 中文排版：宋体正文、黑体标题、两端对齐、首行缩进两字、中英文自动间距
//   4. 目录、章节、图表编号、脚注、页眉与页码
//   5. 杂志双栏与复黑反白色块
//
// 注意：实际交付前请换成有印刷授权的字体，并按印厂要求确认成品尺寸、
//       出血、总墨量（TAC）、PDF 标准与打样。Typst 不输出 PDF/X、裁切线，
//       需在印前软件中处理。

// ── CMYK 印刷色板（全部显式用 cmyk，避免默认 RGB 黑混入）──────────
#let ink   = cmyk(0%, 0%, 0%, 100%)    // 正文单色黑 K100（小字/细线专用）
#let gray  = cmyk(0%, 0%, 0%, 60%)     // 灰阶只用 K，避免 RGB 灰
#let rich  = cmyk(60%, 40%, 40%, 100%) // 大面积深色底用复黑，总墨量 240%
#let brand = cmyk(100%, 80%, 0%, 0%)   // 品牌色
#let white = cmyk(0%, 0%, 0%, 0%)      // 反白文字

// 脚注分隔线默认颜色不是 CMYK，需显式改成印刷色
// （实测不设置时会在 PDF 中混入 ICCBased RGB）
#set footnote.entry(separator: line(length: 30%, stroke: 0.5pt + gray))

// ── 页面：大 32 开成品 + 出血 + 镜像装订边 ──────────────────────
#set page(
  width: 140mm,
  height: 203mm,
  margin: (inside: 22mm, outside: 16mm, top: 22mm, bottom: 18mm),
  bleed: 3mm,
  numbering: "1",
  number-align: center,
  header: context {
    if counter(page).get().first() > 1 [
      #set text(font: "Noto Sans SC", size: 8.5pt, fill: gray)
      #set par(first-line-indent: 0pt)
      排版示例 · 印刷版 #h(1fr) 中文书刊排版
    ]
  },
)

// ── 中文文字与段落 ─────────────────────────────────────────────
#set text(
  font: "Noto Serif SC",      // 换字体前先 `typst fonts` 确认精确族名
  size: 10.5pt,               // 五号
  lang: "zh",
  fill: ink,
  cjk-latin-spacing: auto,    // 中英文/数字混排自动间距
)
#set par(
  justify: true,
  leading: 0.8em,
  first-line-indent: (amount: 2em, all: true),  // 每段首行缩进两字符
)

// ── 标题：黑体、章前分页、品牌色下划线 ──────────────────────────
#set heading(numbering: "1.1")
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  block(above: 1.4em, below: 1.2em)[
    #text(font: "Noto Sans SC", weight: "bold", size: 17pt, fill: ink, it)
    #v(-0.4em)
    #line(length: 100%, stroke: 1.2pt + brand)
  ]
}
#show heading.where(level: 2): it => block(above: 1.1em, below: 0.6em)[
  #text(font: "Noto Sans SC", weight: "bold", size: 12pt, fill: ink, it)
]

// ── 封面 / 扉页示意（正式封面建议单独文件并计算书脊）────────────
#v(2.6cm)
#align(center)[
  #text(font: "Noto Sans SC", weight: "bold", size: 26pt, fill: rich)[Typst 中文排版示例]
  #v(0.5em)
  #text(font: "Noto Sans SC", size: 12pt, fill: brand)[印刷版 · 大 32 开 · CMYK]
]
#v(1fr)
#rect(width: 100%, height: 6mm, fill: rich, stroke: none)
#v(0.4em)
#text(size: 8pt, fill: gray)[本页为封面/扉页示意，成品尺寸 140mm × 203mm，四边各 3mm 出血。]

// ── 目录 ───────────────────────────────────────────────────────
#pagebreak()
#outline(title: [目录], indent: auto, depth: 2)

// ── 正文 ───────────────────────────────────────────────────────
= 中文正文与 CMYK 颜色

这是正文第一段。所有正文文字显式使用 CMYK 单色黑 K100，而不是 Typst 默认的 RGB 黑；英文与数字如 Typst 0.15.1 混排时，由 `cjk-latin-spacing: auto` 自动调整间距。

这是第二段，首行缩进两字符对每一段都生效，段落两端对齐、行距为 0.8em。如图 @fig-color 与表 @tab-colors 所示，印刷稿件中所有色块、线条与文字都应统一使用 CMYK 定义#footnote[脚注同样使用 K100 单色黑；字号可略小于正文。]。

== 图表与脚注

#figure(
  rect(width: 45mm, height: 22mm, fill: brand, stroke: none),
  caption: [使用 CMYK 品牌色的示意图],
) <fig-color>

#show table: set text(size: 9.5pt)
#set table(stroke: 0.5pt + gray, inset: 6pt)
#figure(
  table(
    columns: 3,
    [项目], [颜色写法], [用途],
    [正文黑], [K100], [小字、细线、正文],
    [复黑], [C60 M40 Y40 K100], [大面积深色底],
    [品牌色], [C100 M80 Y0 K0], [色块、强调线],
  ),
  caption: [表格配色同样全部使用 CMYK],
  kind: table,
) <tab-colors>

= 深色块与杂志分栏

#block(
  width: 100%,
  fill: rich,
  inset: 10pt,
  radius: 3pt,
)[
  #set text(fill: white)
  #set par(first-line-indent: 0pt, justify: true)
  *深色色块示例（复黑）*：大面积深色底使用复黑 C60 M40 Y40 K100，总墨量 240%，低于常见铜版纸约 300%–340% 的限制；反白文字避免过细过小，以免套印不准时发虚。
]

#v(0.6em)

#columns(2, gutter: 8mm)[
  #set par(justify: true, first-line-indent: (amount: 2em, all: true))
  杂志分栏示例：这一段位于双栏中的第一栏。栏间距由 `gutter` 控制，中文两端对齐与首行缩进在分栏中同样生效。

  #colbreak()

  第二段：分栏适合杂志、报刊等版式。分栏本身不会改变文字颜色与字体设置，仍然继承正文字体与 K100 单色黑。
]

// 页眉说明（仅示意，上面 header 中按页码 > 1 显示）
#block(above: 1.2em, inset: 8pt, stroke: 0.5pt + gray, radius: 3pt)[
  #set par(first-line-indent: 0pt)
  #text(size: 9pt, fill: gray)[
    印前提醒：交付前用印前工具检查颜色是否全为 CMYK、字体是否嵌入、图片是否为 300ppi 以上；本文件仅演示排版写法，不替代印前预检与打样。
  ]
]
