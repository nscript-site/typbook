// Typst 布局机制示例合集（对应 learning/layout.typ）
//
// 预览：typst compile cookbook/layout1.typ layout1.pdf
//       typst compile cookbook/layout1.typ "preview-{p}.png" --format png
//
// 本文件可直接运行，示例都是真实会渲染的代码，覆盖：
//   1. 盒模型：block（块级、占满宽度）与 box（行内、包裹内容）
//   2. 常用布局函数：pad / align / move、stack / grid / columns、place
//   3. 间距与分页：h / v / linebreak / parbreak / pagebreak
//   4. 测量与内省：measure / layout / context / here
//   5. sticky：让标题与紧随其后的内容一起换页（用缩小页面实际翻页演示）
//   6. 速查

// ── 页面与基础排版 ───────────────────────────────────────────
#set page(width: 16cm, height: auto, margin: 1.4cm, numbering: "1", number-align: center)
#set text(font: "Noto Serif SC", size: 10pt, lang: "zh", cjk-latin-spacing: auto)
#set par(justify: true, leading: 0.85em, spacing: 1em)
#show raw: set text(font: "DejaVu Sans Mono", size: 8.5pt)

#let accent = rgb("#1b6ac9")
#let c1 = rgb("#e3f2fd")
#let c2 = rgb("#fff3e0")
#let c3 = rgb("#e8f5e9")
#let line-col = rgb("#9aa7b8")

#show heading.where(level: 1): it => block(
  above: 1.4em,
  below: 0.6em,
  text(font: "Noto Sans SC", size: 14pt, weight: "bold", fill: accent, it.body),
)
#show heading.where(level: 2): it => block(
  above: 1.0em,
  below: 0.4em,
  text(font: "Noto Sans SC", size: 11.5pt, weight: "bold", fill: rgb("#333333"), it.body),
)

// 统一的边框容器，方便观察占位
#let frame(body) = block(
  width: 100%,
  stroke: 0.5pt + line-col,
  inset: 5pt,
  radius: 2pt,
  body,
)

// ── 1. 盒模型：block 与 box ─────────────────────────────────
= 1. 盒模型：block 与 box

`block` 是块级盒子：前后换行，默认占满可用宽度，内部可断行、可跨页。
`box` 是行内盒子：像一个大字符，只包住内容宽度，不换行。

#frame[
  #block(fill: c1, inset: 4pt, radius: 2pt)[block：占满可用宽度（100%）]
  #box(fill: c3, inset: 4pt, radius: 2pt)[box：只包住内容]
]

`block` 可以指定宽度、高度、内边距和边框；`box` 常用来做行内标签：

#block(width: 60%, fill: c2, stroke: 0.5pt + line-col, inset: 4pt)[
  宽度写成 60% 的 block
]
行内标签示例：#box(fill: c1, stroke: 0.5pt + accent, inset: (x: 4pt, y: 2pt), radius: 2pt)[标签]

// ── 2. 常用布局函数 ─────────────────────────────────────────
= 2. 常用布局函数

== 2.1 pad / align / move

// align：在固定高度的容器里水平 + 垂直居中
#block(width: 100%, height: 20mm, fill: c1, stroke: 0.5pt + line-col, radius: 2pt)[
  #align(center + horizon)[align(center + horizon)：水平垂直居中]
]

// pad：只增加内边距（这里用 block 的 inset 画出边框）
#block(width: 100%, stroke: 0.5pt + line-col, radius: 2pt, inset: 0pt)[
  #pad(x: 6mm, y: 3mm)[pad(x: 6mm, y: 3mm)：只增加内边距]
]

// move：只改变视觉位置，仍然占着原来的位置（包在 box 里才能和前面的文字同一行）
#block(width: 100%, height: 9mm, stroke: 0.5pt + line-col, radius: 2pt, inset: 4pt)[
  原位置 #box(move(dx: 20mm)[move 后右移了 20mm])
]

== 2.2 stack / grid / columns

`stack` 把子块按方向紧密堆叠；`grid` 是二维网格（支持 `1fr`、`gutter`、跨列）；
`columns` 让内容像报纸一样分栏流动，用 `#colbreak()` 手动换栏：

// stack：纵向堆叠三个矩形，间距 1.5mm
#stack(
  dir: ttb,
  spacing: 1.5mm,
  rect(width: 42mm, height: 5mm, fill: c1, stroke: 0.5pt + line-col),
  rect(width: 42mm, height: 5mm, fill: c2, stroke: 0.5pt + line-col),
  rect(width: 42mm, height: 5mm, fill: c3, stroke: 0.5pt + line-col),
)

// grid：1fr 与 2fr 两列、间距 3mm，第一行跨两列
#grid(
  columns: (1fr, 2fr),
  gutter: 3mm,
  grid.cell(colspan: 2, inset: 4pt, fill: c1)[跨两列（grid.cell(colspan: 2)）],
  block(inset: 4pt, fill: c2, width: 100%)[1fr],
  block(inset: 4pt, fill: c3, width: 100%)[2fr],
)

// columns：双栏流式排版，colbreak 手动换栏
#block(width: 100%, stroke: 0.5pt + line-col, inset: 5pt, radius: 2pt)[
  #columns(2, gutter: 8mm)[
    左栏：这里是第一栏的内容，排满后会自动流到右栏。
    #colbreak()
    右栏：用 `#colbreak()` 可以手动换栏。
  ]
]

== 2.3 place：绝对定位（脱离文档流）

`place` 把内容放到父容器的某个对齐点（可再用 `dx` / `dy` 微调），
不占文档流空间，也不会把父容器撑开：

#block(width: 100%, height: 28mm, fill: rgb("#fafbfc"), stroke: 0.5pt + line-col, radius: 2pt)[
  #place(top + left, dx: 3mm, dy: 2mm)[place(top + left)]
  #place(top + right, dx: -3mm, dy: 2mm)[place(top + right)]
  #place(bottom + left, dx: 3mm, dy: -2mm)[place(bottom + left)]
  #place(bottom + right, dx: -3mm, dy: -2mm)[place(bottom + right)]
  #place(center + horizon)[place(center + horizon) 盖印在中间]
]

浮动写法（运行后会把内容排到页面顶部或底部）：

```typ
#place(top, float: true, rect(width: 40mm, height: 6mm, fill: ...))
// figure(placement: top) 内部也是浮动定位
```

// ── 3. 间距与分页 ───────────────────────────────────────────
= 3. 间距与分页：h / v / linebreak / parbreak

`h(1fr)` / `v(1fr)` 是弹性间距，吃掉行尾或容器里剩余的空间；
`linebreak()` 换行不换段，`parbreak()` 另起新段：

// h(1fr)：把“右”推到行尾
#block(width: 100%, stroke: 0.5pt + line-col, inset: 4pt)[
  左 #h(1fr) 右
]

// v(1fr)：把“底部”推到容器底端
#block(width: 100%, height: 15mm, stroke: 0.5pt + line-col, inset: 4pt)[
  顶部 #v(1fr) 底部
]

// linebreak 与 parbreak
#block(width: 100%, stroke: 0.5pt + line-col, inset: 4pt)[
  第一行 #linebreak() 第二行（换行不换段）
  #parbreak()
  这是新段落（相当于空一行）
]

真正的分页用 `#pagebreak()`；`#pagebreak(weak: true)` 在已经位于页首时
不会多产生一页空白页。下一节会通过缩小页面高度实际触发自动分页。

// ── 4. measure / layout / context / here ────────────────────
= 4. 测量与内省：measure / layout / context / here

这些函数都要读取布局结果，所以必须处于 `context` 中（或放在 `context` 内调用）：

#let sample = [Hello Typst]
#context [measure(sample).width = #measure(sample).width]

// layout 把容器给出的可用尺寸交给回调，回调返回要排版的内容
#block(width: 80mm, height: 16mm, stroke: 0.5pt + line-col, inset: 4pt)[
  #layout(size => [layout 可用尺寸：#size.width × #size.height])
]

#context [here().page() = #here().page()，here().position().x = #here().position().x]

#context [当前页：第 #counter(page).display() 页]

注意：页面高度为 `auto` 时，`layout` 得到的 `height` 可能是 `float.inf`；
把 `layout` 放进固定高度的容器（如上面的 16mm 高 `block`）才能拿到确定的高度。

// ── 5. sticky：与后续内容一起换页 ───────────────────────────
= 5. 分页与 sticky

`block(sticky: true)` 让一个块与紧随其后的内容“粘”在一起：
如果后面的内容放不进当前页，sticky 块会跟着它一起换到下一页，
避免标题孤零零地留在页底。

下面把页面改成固定高度 62mm、页边距 9mm（内容区高 = 62 − 2×9 = 44mm），
连续两页演示。第一组标题没有 sticky：

#set page(width: 16cm, height: 62mm, margin: 9mm, numbering: "1", number-align: center)

#block(width: 100%, height: 28mm, fill: c1, stroke: 0.5pt + line-col, inset: 4pt)[
  占位内容：高 28mm
]
#block(width: 100%, height: 7mm, fill: c2, stroke: 0.5pt + line-col, inset: 3pt)[
  小节标题（sticky: false）：高 7mm
]
#block(width: 100%, height: 18mm, fill: c3, stroke: 0.5pt + line-col, inset: 4pt)[
  正文块：高 18mm，本页放不下 → 翻到下一页
]

#pagebreak()

第二组标题加了 `sticky: true`：占位 28mm + 标题 7mm = 35mm ≤ 44mm，
标题本来放得下，但后面的正文块 18mm 放不下，于是标题会被一起带到下一页：

#block(width: 100%, height: 28mm, fill: c1, stroke: 0.5pt + line-col, inset: 4pt)[
  占位内容：高 28mm
]
#block(sticky: true, width: 100%, height: 7mm, fill: c2, stroke: 0.5pt + line-col, inset: 3pt)[
  小节标题（sticky: true）：高 7mm
]
#block(width: 100%, height: 18mm, fill: c3, stroke: 0.5pt + line-col, inset: 4pt)[
  正文块：高 18mm，标题跟着一起翻到下一页
]

// 恢复页面设置（页面属性变化也会开启新的一页）
#set page(width: 16cm, height: auto, margin: 1.4cm, numbering: "1", number-align: center)

从上面的实际分页可以观察到：

- 没有 `sticky` 时：标题留在前一页页底，正文块单独翻页。
- `sticky: true` 时：标题与正文块一起翻到下一页，前一页只剩占位内容。
- 连续的 sticky 块会成串一起移动；文末没有后续内容时 sticky 块留在原页。
- sticky 只阻止“块与后续内容之间”分页，不阻止块自身内部跨页；要整块不拆用 `block(breakable: false)`。

// ── 6. 速查 ─────────────────────────────────────────────────
= 6. 速查

```typ
// 占位与对齐
#block(width: 60%, height: 20mm, inset: 5pt, fill: c1, stroke: 0.5pt, sticky: true)[...]
#box(stroke: 0.5pt, inset: 3pt)[...]
#align(center + horizon)[...]
#pad(x: 6mm, y: 3mm)[...]
#move(dx: 4mm, dy: -1mm)[...]

// 堆叠与分栏
#stack(dir: ttb, spacing: 1.5mm, ...)
#grid(columns: (1fr, 2fr), gutter: 3mm, ...)
#columns(2, gutter: 8mm)[... #colbreak() ...]

// 定位 / 浮动
#place(top + right, dx: -3mm, dy: 2mm)[...]
#place(top, float: true, ...)

// 间距与分页
#h(1fr)  #v(1fr)  #linebreak()  #parbreak()  #pagebreak(weak: true)

// 测量与内省（需要 context）
#context [宽：#measure([Hello]).width]
#layout(size => [#size.width × #size.height])
#context [第 #here().page() 页]
```

对照记忆：*block / box* 决定“占多大、能不能断”；*stack / grid / columns* 决定“怎么排成行、列、栏”；
*place / move* 决定“是否脱离文档流”；*sticky* 决定“是否与后面的内容一起换页”；
*measure / layout / context / here* 决定“布局如何读取自身结果并迭代”。
