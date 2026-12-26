#import "template/template.typ": *
#show: template

= Typst 的布局机制、布局函数与 sticky 机制

#blockquote[
一句话印象：Typst 先把标记 / 代码求值成一棵 content 树，应用 `set` / `show` 规则（realize），
再由布局引擎把块级内容按"可用区域"断行、分页、装进一页页 frame；
`block` / `box` 决定内容如何占位，`place` / `float` 让元素脱离文档流，
`sticky` 则让一个块与紧随其后的内容"粘"在一起、不被分页拆开。
]

本文标注"实测"的结论均在 Typst 0.15.1 上验证过。解析 / 求值 / 导出的完整管线见 `learning/process.md`，本文重点放在布局本身。

== 0. 先建立直觉：布局到底是什么

把 Typst 想象成"把 content 装进纸张"：

- *约束（constraint）*：每个元素能用的空间由父容器给出——通常是页面去掉页边距后的*版心区域*（宽 × 高），也可能是分栏的一栏、表格的一个单元格、`block(width: ...)` 指定的盒子。
- *内容流（flow）*：普通块级元素（段落、标题、`block`、`figure`、表格等）按顺序自上而下流入当前区域；当前区域放不下时，*可断*的内容会被拆到下一区域（下一页或下一栏）。
- *内在尺寸（intrinsic size）*：文字、`box` 等先量出自身需要的大小，再决定如何摆放；`block` 默认撑满可用宽度，`box` 只占内容宽度（实测）。
- *脱离文档流*：`place` / `float` 把内容放到指定位置或页顶 / 页底，*不占* 正常流的空间；`move` 只在视觉上偏移、仍占原来的空间。
- *目标*：最终得到每页的 frame（一组带坐标的已定位元素），再交给导出后端渲染成 PDF、PNG、SVG 等。

== 1. 布局流程与关键术语

#figure(
  box(width: 160mm, height: 44mm, {
    let bw = 30mm
    let bh = 12mm
    let y = 9mm
    let labels = (
      ([① 求值 eval], [标记 / 代码 → content 树]),
      ([② realize], [应用 set / show 规则]),
      ([③ layout], [断行、分页、迭代求解]),
      ([④ frame 导出], [已定位页面 → PDF / PNG]),
    )
    for (i, (title, sub)) in labels.enumerate() {
      let x = 4mm + i * 39mm
      place(top + left, dx: x, dy: y, box(
        width: bw,
        height: bh,
        fill: cmyk(0%, 0%, 0%, 4%),
        stroke: 0.5pt + cmyk(0%, 0%, 0%, 45%),
        radius: 1.5pt,
      ))
      place(top + left, dx: x, dy: y + 2.7mm, box(
        width: bw,
        align(center, text(font: "Noto Sans SC", size: 7pt, weight: "bold", fill: cmyk(0%, 0%, 0%, 100%), title)),
      ))
      place(top + left, dx: x, dy: y + 7.2mm, box(
        width: bw,
        align(center, text(font: "Noto Sans SC", size: 6.2pt, fill: cmyk(0%, 0%, 0%, 70%), sub)),
      ))
      if i < 3 {
        diag-arrow((x + bw + 0.5mm, y + bh / 2), (x + 38.5mm, y + bh / 2), paint: cmyk(0%, 0%, 0%, 60%))
      }
    }
    // 迭代回路：layout → realize
    let cx3 = 4mm + 2 * 39mm + bw / 2
    let cx2 = 4mm + 1 * 39mm + bw / 2
    let ly = 31mm
    place(top + left, line(start: (cx3, y + bh), end: (cx3, ly), stroke: 0.45pt + cmyk(0%, 0%, 0%, 55%)))
    place(top + left, line(start: (cx3, ly), end: (cx2, ly), stroke: 0.45pt + cmyk(0%, 0%, 0%, 55%)))
    diag-arrow((cx2, ly), (cx2, y + bh + 0.5mm), paint: cmyk(0%, 0%, 0%, 55%))
    dlabel(55mm, 34.5mm, [context / measure / here / query 读取布局结果 → 重复布局直到收敛（不收敛会给出警告）], size: 6.6pt, fill: cmyk(0%, 0%, 0%, 72%))
    dlabel(4mm, 2mm, [布局机制：先求值成 content，再应用样式规则，最后按页面区域断行、分页并迭代求解], size: 7pt, fill: cmyk(0%, 0%, 0%, 70%))
  }),
  caption: [Typst 布局流程与迭代示意],
  gap: 5pt,
)

各阶段的分工：

#table(
  columns: (auto, 1fr, auto),
  align: left,
  table.header([阶段], [做什么], [相关写法]),
  [求值（eval）], [执行 Typst 代码，把标记 / 代码变成 content 值（文本、元素、序列等）], [`let`、`[...]`、`#` 插值],
  [realize], [套用 `set` / `show` 规则、解析样式与本地化，得到"已实现"的内容], [`set`、`show`、`style`],
  [layout], [测量文字、断行、计算块尺寸；块级内容按区域高度分页 / 分栏，处理 `place` / `float` / `sticky`], [`block`、`grid`、`columns`、`page`、`place`],
  [frame / 导出], [把已定位的 frame 按页组合，交给 PDF / PNG / SVG / HTML 后端], [`typst compile`],
)

*布局是迭代的*：`context`、`measure`、`here`、计数器、交叉引用和 `query` 都要读取"布局结果"（位置、页码、尺寸），而布局又受它们影响。Typst 会重复执行布局直到结果稳定（不收敛时会给出警告）；每轮结果由 comemo 缓存，因此增量编译仍然很快。

== 2. 盒模型：block 与 box

Typst 只有两个最基础的布局盒子：

#table(
  columns: (auto, 1fr, 1fr),
  align: left,
  table.header([对比项], [`block`（块级）], [`box`（行内）]),
  [排列方式], [单独成块，前后换行，自上而下流入页面], [像一个大字符，可与其他行内内容并排],
  [默认宽度], [撑满可用宽度（100%）], [包裹内容（auto）],
  [跨页 / 换行], [可断行、可跨页（实测默认 `breakable: true`）], [不可断开，保持在一行],
  [常用参数], [`width` / `height`、`above` / `below`、`inset` / `outset`、`fill` / `stroke` / `radius`、`clip`、`breakable`、`sticky`], [`width` / `height`、`inset` / `outset`、`fill` / `stroke` / `radius`、`baseline`],
  [典型用途], [段落块、引用块、标题、图注、带底色的提示框、sticky 绑定], [行内代码、标签、小图标、按钮式文本、短小的不换行片段],
)

```typ
#block(
  width: 60mm,
  inset: 6pt,
  fill: cmyk(0%, 0%, 0%, 4%),
  stroke: 0.5pt + cmyk(0%, 0%, 0%, 40%),
  radius: 2pt,
)[block 默认占满可用宽度，内部可以断行、跨页。]

#box(stroke: 0.5pt, inset: 4pt)[box 只包住内容]
```

要点与实测：

- `block(width: ...)` 接受绝对长度、相对长度（`50%`）或 `auto`；*不能*写 `1fr`——实测报错 `expected relative length or auto, found fraction`。`fr` 是"分数"，只用于 `grid` / `stack` 等支持轨道或分数分配的容器。
- `block(breakable: false)`：块自身不跨页。放不下时整块移到下一页（实测）；如果块本身比一页还高，它会溢出页面而不是自动拆分（实测）。`block(clip: true)` 可裁掉溢出部分。
- `block(above: ..., below: ...)` 控制块前后间距（类似段落间距）；`block(sticky: true)` 见第 5 节。
- `pad(x: 2mm, y: 1mm)[...]` 给内容加内边距；`align(center)[...]` 对齐内容；`move(dx: 4mm, dy: -2mm)[...]` 仅做视觉位移，仍占原位置（可能与其他内容重叠）。
- 实测：`block` 默认占满整行宽度、`box` 只占内容宽度——可用一圈边框直观验证。

== 3. 布局函数分类总览

#table(
  columns: (auto, auto, 1fr),
  align: left,
  table.header([类别], [代表函数], [作用 / 典型用途]),
  [盒与容器], [`block`、`box`、`pad`、`align`、`move`], [控制内容如何占位、内边距、对齐与视觉偏移],
  [堆叠 / 轨道], [`stack`、`grid`、`columns`、`colbreak`], [紧密堆叠、二维网格与分数轨道、多栏流式排版与换栏],
  [定位 / 浮动], [`place`、`place(float: true)`、`figure(placement: ...)`], [绝对定位、盖印、页顶 / 页底浮动、脱离文档流],
  [间距 / 分页], [`h`、`v`、`linebreak`、`parbreak`、`pagebreak`、`page`], [水平 / 垂直空白、强制换行分段、分页与页面设置],
  [测量 / 内省], [`measure`、`layout`、`context`、`here`、`locate`、`query`], [读取尺寸、容器可用大小、当前位置与页面查询，驱动迭代布局],
  [尺寸单位], [`pt`、`mm`、`cm`、`in`、`em`、`rem`、`%`、`fr`、`auto`], [绝对长度、相对字号、相对容器、分数分配与自动尺寸],
)

几个容易混淆的点：

- `align` / `grid` / `stack` / `place` 不是"另一套排版系统"，它们最终都会生成可被 layout 放置的 content。
- `figure` 与 `table` 是建立在 `block` / `grid` / `place` 之上的*结构型元素*：`table` 基于网格，`figure` 基于块 + 题注 + 浮动位置；`outline`、`list`、`enum` 则是带特定排版的容器。
- `place` 与 `move` 的区别是"占不占位"：`place` 不占文档流，`move` 占位（只是挪了视觉位置）。

== 4. 常用布局函数逐项说明

=== 4.1 block / box / pad / align / move

```typ
#block(width: 60mm)[占满 60mm 宽的块]

#box(stroke: 0.5pt, inset: 3pt, radius: 2pt)[行内小盒]

#pad(x: 4mm, y: 2mm)[
  给内容四周留白（pad 是"带内边距的块"）
]

#align(center)[居中一行]

#move(dx: 5mm, dy: -1mm)[视觉上右移 5mm，但原位置仍被占用]
```

- `align(center)[...]` 只影响块内水平对齐；`align(center + horizon)[...]` 可在有固定高度的容器内水平 + 垂直居中（常见于色块、图框）。
- `move` 不会触发重新排版，可能导致文字压在一起；要"占位之外的精确摆放"用 `place`。

=== 4.2 stack / grid / columns

```typ
// stack：把子块按方向紧密堆叠（dir 可为 ltr / ttb / rtl / btt），spacing 控制间隔
#stack(
  dir: ttb,
  spacing: 2mm,
  rect(width: 30mm, height: 6mm, fill: cmyk(0%, 0%, 0%, 8%)),
  rect(width: 30mm, height: 6mm, fill: cmyk(0%, 0%, 0%, 16%)),
)

// grid：二维网格，支持 1fr 分数轨道、gutter 间隔
#grid(
  columns: (1fr, 2fr),
  gutter: 4mm,
  block(stroke: 0.5pt, width: 100%)[1 份],
  block(stroke: 0.5pt, width: 100%)[2 份],
)

// columns：多栏流式排版，用 colbreak() 强制换栏
#columns(2, gutter: 8mm)[
  左栏正文……
  #colbreak()
  右栏正文……
]
```

- `stack` 适合"一小堆"需要紧密相邻的盒子；`grid` 是按行列对齐的二维布局，表格 `table` 就建立在网格之上；`columns` 让内容像报纸一样从一栏流到下一栏，放不下自动换栏（也可 `#colbreak()` 手动换栏）。
- 分数单位 `fr` 只在支持它的容器里有效（`grid`、`stack` 等）；`block(width: 1fr)` 会报错（实测）。

=== 4.3 place / float / move

```typ
// 绝对定位：相对于父容器（通常是页面版心或所在 block / box）的某个对齐点放置，不占文档流空间
#place(top + right, dx: -5mm, dy: 5mm, box(stroke: 0.5pt)[盖印文字])

// 浮动：脱离文档流，浮到页（或栏）的顶部 / 底部
#place(top, float: true, rect(width: 40mm, height: 8mm, fill: cmyk(0%, 0%, 0%, 8%)))

// 视觉偏移：仍保留原占位
#move(dx: 4mm, dy: 0mm)[偏移但占位]
```

- `place` 的定位点可以是 `top + left`、`bottom + center` 等对齐组合；`dx` / `dy` 在此基础上微调。`place` 的内容不撑开父容器，也不影响后续内容的排布，因此容易重叠，需自行留白。
- `place(..., float: true)` 把内容提到页顶 / 页底类似"浮动体"；`figure(placement: top / bottom)` 内部就是用浮动机制实现的。
- 实测 0.15.1 的 `place`、`box`、`figure` *没有* `sticky` 参数（报 `unexpected argument: sticky`）；sticky 只属于 `block`（见第 5 节）。

=== 4.4 h / v / linebreak / parbreak / pagebreak

```typ
#h(1fr)  // 弹性水平空白：把后面的内容推到行尾

#v(1fr)  // 弹性垂直空白：吃掉当前区域剩余高度

第一行 #linebreak() 第二行（换行不换段）
#parbreak()
这是新段落（相当于空一行）
#pagebreak(weak: true)  // 弱分页：若已在页首则不产生空白页
```

- `h(1em)`、`v(2mm)` 是固定间距；`h(1fr)` / `v(1fr)` 是弹性间距（实测可编译）。
- 换行用 `linebreak()`，分段用 `parbreak()` 或空行；分页用 `pagebreak()`，`weak: true` 用于"章标题前分页"这类场景，避免连续分页产生空白页。

=== 4.5 page / header / footer

```typ
#set page(
  width: 140mm,
  height: 203mm,
  margin: (inside: 22mm, outside: 16mm, top: 20mm, bottom: 18mm),
  numbering: "1",
  number-align: center,
  header: context {
    if counter(page).get().first() > 1 [
      #set text(size: 9pt, fill: cmyk(0%, 0%, 0%, 60%))
      书名 #h(1fr) 章标题
    ]
  },
)
```

- `page` 是最外层的"区域供应者"：版心尺寸 = 页面尺寸 − 页边距；内容放满一个版心区域就进入下一页。
- `header` / `footer` / `background` 也是布局内容，可用 `context` 读取当前页码等；`inside` / `outside` 会按奇偶页自动镜像（印刷场景见 `learning/print.typ`）。
- 页面级分页：`#pagebreak()`；分栏内的换栏：`#colbreak()`。

=== 4.6 measure / layout / context / here

```typ
// measure：量出内容的尺寸（必须处于 context 中；实测直接调用会报
// "can only be used when context is known"）
#context [
  这段文字的宽度约为 #measure([Hello Typst]).width
]

// layout：把所在容器给出的可用尺寸交给回调，回调返回要排版的内容
#layout(size => [
  我在容器里可用的尺寸是 #size.width × #size.height
])

// here：当前位置（同样需要 context）
#context [
  当前位于第 #counter(page).get().first() 页
]
```

- `measure` 适合做"根据内容宽度画边框 / 定位"；`layout` 适合让内容自适应容器宽高；`here()` / `locate` 取得位置；`query` 查询全文元素位置（见 `learning/query.md`、`learning/context_state.md`、`learning/counter.md`）。
- `layout(size => ...)` 中 `size.height` 在高度不受限时拿到的是所在区域可用高度（实测：40mm 宽的块里得到宽度 113.39pt，高度为剩余区域高度 124.72pt）。不要假设它是内容高度。
- 这些函数让布局"自引用"，因此 Typst 需要多轮布局才能收敛；这也是布局阶段反复迭代的直接原因。

=== 4.7 结构型布局元素

- `table` / `grid`：按行、列、轨道排版，支持表头跨页重复（`table.header`）、单元格合并（`table.cell(colspan: ..., rowspan: ...)`）等。
- `figure`：把内容、题注和编号包成整体，`placement: top / bottom` 时作为浮动体排到页顶 / 页底；`figure` 默认不可断开。
- `list` / `enum` / `terms` / `outline`：带缩进或自动生成的块级容器，`outline` 根据标题生成目录。
- `columns`：并非独立页面，而是当前区域内的多栏排版容器；跨栏内容可配合 `place(top + center, float: true, ...)` 的浮动定位实现（`scope: "parent"` 目前只用于浮动定位，单独使用会报错，实测）。

== 5. sticky 机制

=== 5.1 是什么、解决什么问题

默认情况下，块级内容按顺序填充页面：如果"标题"刚好排到页底、而它后面的"正文块"在本页放不下，就会出现*孤零零的标题留在页底、正文翻到下一页*。`block(sticky: true)` 让这个块"粘住"紧随其后的内容：*如果紧邻的后续块在当前区域放不下，sticky 块跟着它一起移到下一个区域（下一页或下一栏）*。

```typ
#block(sticky: true)[
  小节标题（不想单独留在页底）
]
紧接着的正文或大块内容……
```

#figure(
  box(width: 160mm, height: 76mm, {
    let pw = 30mm
    let ph = 40mm
    let py = 14mm

    // 左组：sticky: false
    dlabel(8mm, 3mm, [sticky: false（普通块）：标题留页底、正文下页], weight: "bold", size: 6.8pt, fill: cmyk(0%, 0%, 0%, 85%))
    for (x, lbl) in ((8mm, [第 1 页]), (44mm, [第 2 页])) {
      place(top + left, dx: x, dy: py, box(width: pw, height: ph, fill: none, stroke: 0.5pt + cmyk(0%, 0%, 0%, 45%)))
      dlabel(x, py + ph + 1.5mm, lbl, size: 6.2pt, fill: cmyk(0%, 0%, 0%, 70%))
    }
    place(top + left, dx: 10mm, dy: py + 2mm, box(width: pw - 4mm, height: 22mm, fill: cmyk(0%, 0%, 0%, 6%), align(center + horizon, text(font: "Noto Sans SC", size: 6pt, fill: cmyk(0%, 0%, 0%, 65%), [占位内容]))))
    place(top + left, dx: 10mm, dy: py + ph - 8mm, box(width: pw - 4mm, height: 5mm, fill: cmyk(0%, 0%, 0%, 14%), stroke: 0.3pt + cmyk(0%, 0%, 0%, 25%), align(center + horizon, text(font: "Noto Sans SC", size: 6pt, fill: cmyk(0%, 0%, 0%, 90%), [标题]))))
    place(top + left, dx: 46mm, dy: py + 2mm, box(width: pw - 4mm, height: 10mm, fill: cmyk(0%, 0%, 0%, 8%), align(center + horizon, text(font: "Noto Sans SC", size: 6pt, fill: cmyk(0%, 0%, 0%, 80%), [正文块]))))
    diag-arrow((39mm, py + 16mm), (43mm, py + 16mm), paint: cmyk(0%, 0%, 0%, 55%), head: 1.2mm)

    // 右组：sticky: true
    dlabel(88mm, 3mm, [sticky: true：标题跟正文一起翻页], weight: "bold", size: 6.8pt, fill: cmyk(0%, 0%, 0%, 85%))
    for (x, lbl) in ((88mm, [第 1 页]), (124mm, [第 2 页])) {
      place(top + left, dx: x, dy: py, box(width: pw, height: ph, fill: none, stroke: 0.5pt + cmyk(0%, 0%, 0%, 45%)))
      dlabel(x, py + ph + 1.5mm, lbl, size: 6.2pt, fill: cmyk(0%, 0%, 0%, 70%))
    }
    place(top + left, dx: 90mm, dy: py + 2mm, box(width: pw - 4mm, height: 22mm, fill: cmyk(0%, 0%, 0%, 6%), align(center + horizon, text(font: "Noto Sans SC", size: 6pt, fill: cmyk(0%, 0%, 0%, 65%), [占位内容]))))
    place(top + left, dx: 126mm, dy: py + 2mm, box(width: pw - 4mm, height: 5mm, fill: cmyk(0%, 0%, 0%, 14%), stroke: 0.3pt + cmyk(0%, 0%, 0%, 25%), align(center + horizon, text(font: "Noto Sans SC", size: 6pt, fill: cmyk(0%, 0%, 0%, 90%), [标题]))))
    place(top + left, dx: 126mm, dy: py + 9mm, box(width: pw - 4mm, height: 10mm, fill: cmyk(0%, 0%, 0%, 8%), align(center + horizon, text(font: "Noto Sans SC", size: 6pt, fill: cmyk(0%, 0%, 0%, 80%), [正文块]))))
    diag-arrow((119mm, py + 16mm), (123mm, py + 16mm), paint: cmyk(0%, 0%, 0%, 55%), head: 1.2mm)

    dlabel(8mm, 61mm, [实测：sticky 块与紧随其后的块放不进当前页时一起换页；多个连续的 sticky 块会成串一起移动。], size: 6.6pt, fill: cmyk(0%, 0%, 0%, 72%))
    dlabel(8mm, 66.5mm, [文末没有后续内容时 sticky 块留在原页；sticky 只阻止块后立即分页，不阻止块内部跨页（block 默认 breakable: true）。], size: 6.6pt, fill: cmyk(0%, 0%, 0%, 72%))
  }),
  caption: [sticky: false 与 sticky: true 的分页行为对比],
  gap: 5pt,
)

=== 5.2 实测行为清单（Typst 0.15.1）

页高 50mm、上下页边距 5mm 的测试中：

- 普通块（`sticky: false` 或未设置）：标题留在第 1 页页底，正文块在第 2 页。
- `block(sticky: true)`：标题与正文块一起移到第 2 页。
- 连续的 sticky 块会*传递*：`sticky A`、`sticky B` 后接正文块时，若正文块放不下，A、B、正文块整组一起移到下一页。
- 后续内容本身很高（超过一页）时：sticky 块随后续内容的*第一段*一起移到下一页，剩余部分继续往后排。
- 文末的 sticky 块之后没有内容：它留在原页，不会被单独推到新页。
- 后续块能放下时：sticky 块与后续块正常留在当前页，效果与普通块相同。
- 标题（`heading`）*默认就具有 sticky 语义*：实测默认 `= 标题` 以及本模板重写后的标题都会随其后正文一起换页。
- `sticky` 只影响"块与其后内容之间是否允许分页"，*不影响块自身是否可断*。若 sticky 块内部很长，仍可能在块内部分页（`block` 默认 `breakable: true`）；需要整块不拆时同时写 `breakable: false`（注意内容超过一页会溢出）。

=== 5.3 与相关机制对比

#block(breakable: false, table(
  columns: (auto, 1fr, 1.2fr),
  align: left,
  table.header([机制], [效果], [注意]),
  [`block(sticky: true)`], [与紧随其后的块"绑定"：后续块放不下当前区域时一起换页], [只属于 `block`（实测 `place` / `box` / `figure` 不支持）；不阻止块内断页],
  [`block(breakable: false)`], [块自身不在内部跨页；放不下时整体移到下一页], [若高于一页会溢出；不绑定后续内容],
  [`pagebreak(weak: true)`], [显式强制分页；已在页首时不产生空白页], [人为分页，与内容是否放得下无关],
  [`place(..., float: true)`], [脱离文档流，浮动到页 / 栏顶部或底部], [不占位，不参与流式顺序],
  [`place(...)` 绝对定位], [放到父容器指定对齐点并偏移], [不占位、可能重叠，需要自己留出空间],
))

== 6. 常见误区

#table(
  columns: (auto, 1fr),
  align: left,
  table.header([误区], [实际情况]),
  [`block` 默认不跨页], [实测默认 `breakable: true`，可跨页；需要整体不拆要写 `breakable: false`],
  [`block(width: 1fr)` 可以像网格一样分份], [实测报 `expected relative length or auto, found fraction`；`fr` 只在 `grid` / `stack` 等支持分数的容器里用],
  [用 `move` 调整布局], [`move` 只做视觉平移，仍占原位置，可能导致重叠；要重新占位用布局容器，要脱离文档流用 `place`],
  [以为 `place` 会把父容器撑开], [`place` 不占文档流，不影响后续排版；需要留白用 `block(height: ...)` 或外边距],
  [以为 `sticky: true` 能防止块内断页], [sticky 只阻止块后立即分页；块自身是否可断由 `breakable` 决定],
  [`place` / `box` / `figure` 也能写 `sticky: true`], [实测均报 `unexpected argument: sticky`；只有 `block` 支持],
  [直接调用 `measure` / `here`], [实测报 `can only be used when context is known`，必须放在 `context` 内],
  [`layout(size => ...)` 里的 `size` 是内容尺寸], [它是所在容器给出的可用尺寸；高度不受限时可能是区域剩余高度],
  [把 `heading` 的自定义 show 规则当成普通块], [标题默认 sticky（实测默认与模板重写后的标题都会随正文换页）],
)

== 7. 速查

```typ
// 占位与对齐
#block(width: 60mm, inset: 6pt, fill: cmyk(0%, 0%, 0%, 4%), sticky: true)[...]
#box(stroke: 0.5pt)[...]
#align(center + horizon)[...]

// 堆叠与分栏
#stack(dir: ttb, spacing: 2mm, ...)
#grid(columns: (1fr, 2fr), gutter: 4mm, ...)
#columns(2, gutter: 8mm)[... #colbreak() ...]

// 定位 / 浮动 / 偏移
#place(top + right, dx: -5mm, dy: 5mm)[...]
#place(top, float: true, ...)
#move(dx: 4mm, dy: 0mm)[...]

// 间距与分页
#h(1fr)  #v(1fr)  #linebreak()  #parbreak()  #pagebreak(weak: true)

// 测量与内省（需要 context）
#context [宽：#measure([Hello]).width]
#layout(size => [... #size.width ...])
```

对照记忆：*block / box* 决定"占多大、能不能断"；*stack / grid / columns* 决定"怎么排成行、列、栏"；*place / float / move* 决定"是否脱离文档流"；*sticky* 决定"是否与后面的内容一起换页"；*measure / layout / context / here* 决定"布局如何读取自身结果并迭代"。
