// 公共样式与设置模板（供 learning/*.typ 等文档复用）
// 用法：
//   #import "template/template.typ": *
//   #show: template
// 导入后即可直接使用 blockquote / horizontalrule / dlabel / diag-arrow / pixel-grid。
//
// 颜色约定（与 print.typ 一致）：所有颜色一律用 cmyk() 定义，
// 不使用 rgb() / 十六进制 / luma() / 内置颜色名；灰度只调 K 版，纸白用 0% K。
//
// h1 / h2 样式可覆盖（只需写想改的键，其余用默认值）：
//   #show: template.with(
//     h1: (size: 18pt, align: center, fill: cmyk(10%, 0%, 0%, 0%)),
//     h2: (size: 13pt, weight: "bold", fill: cmyk(80%, 0%, 0%, 0%)),
//   )
// 可用键：font / size / weight / fill / align / above / below。

// ---------- 公共辅助函数 ----------
// 引用块（Pandoc 输出中的 blockquote）
#let blockquote(body) = block(
  width: 100%,
  fill: cmyk(0%, 0%, 0%, 4%),
  stroke: (left: 2pt + cmyk(0%, 0%, 0%, 45%)),
  inset: (left: 10pt, right: 8pt, y: 6pt),
  radius: 2pt,
  body,
)

// 分隔线
#let horizontalrule = block(
  above: 0.5em,
  below: 0.5em,
  line(length: 100%, stroke: 0.5pt + cmyk(0%, 0%, 0%, 30%)),
)

// 矢量示意图辅助函数
#let dlabel(dx, dy, body, size: 7pt, fill: cmyk(0%, 0%, 0%, 75%), weight: "regular") = place(
  top + left,
  dx: dx,
  dy: dy,
  text(font: "Noto Sans SC", size: size, fill: fill, weight: weight, body),
)

// 水平 / 垂直箭头（仅用于示意图）
#let diag-arrow(from, to, paint: cmyk(0%, 0%, 0%, 70%), stroke: 0.5pt, head: 1.6mm) = {
  let (x1, y1) = from
  let (x2, y2) = to
  place(top + left, line(start: (x1, y1), end: (x2, y2), stroke: stroke + paint))
  if y1 == y2 {
    let dir = if x2 > x1 { -1 } else { 1 }
    place(top + left, polygon(
      fill: paint,
      (x2, y2),
      (x2 + dir * head, y2 - head * 0.55),
      (x2 + dir * head, y2 + head * 0.55),
    ))
  } else {
    let dir = if y2 > y1 { -1 } else { 1 }
    place(top + left, polygon(
      fill: paint,
      (x2, y2),
      (x2 - head * 0.55, y2 + dir * head),
      (x2 + head * 0.55, y2 + dir * head),
    ))
  }
}

// 像素网格示意（用于解释有效 PPI）
#let pixel-grid(x, y, w, h, cols, rows) = {
  let cw = w / cols
  let ch = h / rows
  for r in range(rows) {
    for c in range(cols) {
      place(top + left, dx: x + c * cw, dy: y + r * ch, rect(
        width: cw,
        height: ch,
        fill: if calc.odd(r + c) { cmyk(0%, 0%, 0%, 20%) } else { cmyk(0%, 0%, 0%, 6%) },
        stroke: 0.2pt + cmyk(0%, 0%, 0%, 30%),
      ))
    }
  }
  place(top + left, dx: x, dy: y, rect(width: w, height: h, fill: none, stroke: 0.8pt + cmyk(0%, 0%, 0%, 80%)))
}

// ---------- 标题样式（h1 / h2 可通过 template 参数覆盖） ----------
#let h1-default = (
  font: "Noto Sans SC",
  size: 14pt,
  weight: "bold",
  fill: cmyk(0%, 0%, 0%, 100%),
  align: center,
  above: 1.4em,
  below: 0.9em,
)
#let h2-default = (
  font: "Noto Sans SC",
  size: 12pt,
  weight: "bold",
  fill: cmyk(0%, 0%, 0%, 100%),
  align: left,
  above: 1.2em,
  below: 0.7em,
)

#let heading-render(style, it) = block(
  width: 100%,
  above: style.at("above", default: 1.2em),
  below: style.at("below", default: 0.7em),
  align(
    style.at("align", default: left),
    text(
      font: style.at("font", default: "Noto Sans SC"),
      size: style.at("size", default: 12pt),
      weight: style.at("weight", default: "bold"),
      fill: style.at("fill", default: cmyk(0%, 0%, 0%, 100%)),
      it,
    ),
  ),
)

// ---------- 页面与文字样式 ----------
#let template(h1: (:), h2: (:), body) = {
  // 用传入的 h1 / h2 覆盖默认样式（未传的键保持默认）
  let h1-style = (:)
  for (k, v) in h1-default { h1-style.insert(k, v) }
  for (k, v) in h1 { h1-style.insert(k, v) }
  let h2-style = (:)
  for (k, v) in h2-default { h2-style.insert(k, v) }
  for (k, v) in h2 { h2-style.insert(k, v) }

  set page(
    width: 210mm,
    height: 297mm,
    margin: (x: 2cm, top: 2.2cm, bottom: 2.2cm),
    numbering: "1",
    number-align: center,
    fill: cmyk(0%, 0%, 0%, 0%),
  )
  // 正文单色黑 K100（必须显式指定，否则默认黑在 PDF 里是 ICCBased sRGB）
  set text(
    font: "Noto Serif SC",
    size: 10pt,
    lang: "zh",
    cjk-latin-spacing: auto,
    fill: cmyk(0%, 0%, 0%, 100%),
  )
  set par(justify: true, leading: 0.9em, spacing: 1.5em, first-line-indent: 0pt)

  show heading: set text(font: "Noto Sans SC")
  show heading.where(level: 1): it => heading-render(h1-style, it)
  show heading.where(level: 2): it => heading-render(h2-style, it)
  // 代码块关闭默认彩色高亮（内置主题是 RGB 色），统一用 K100 印刷色
  show raw: set text(font: "DejaVu Sans Mono", size: 8.5pt, fill: cmyk(0%, 0%, 0%, 100%))
  set raw(theme: none)
  show table.header: set text(weight: "bold")
  set table(stroke: 0.5pt + cmyk(0%, 0%, 0%, 33%), inset: (x: 6pt, y: 4pt))

  body
}
