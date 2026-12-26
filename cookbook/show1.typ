// show 规则示例合集
//
// 记忆口诀：
//   set   改默认参数（外观），不碰内容
//   show  匹配内容并重写/包装，能做任意变换
// 规则既受作用域限制，也只在它后面的内容上生效；同一目标有多条规则时，后写的优先。

#set page(width: 14cm, height: auto, margin: 1.5cm)
#set text(size: 10.5pt)

// ── 1. 字符串匹配：把正文里的 TODO 统一变红加粗 ─────────────
#show "TODO": text.with(fill: rgb("#d32f2f"), weight: "bold")

= 示例：字符串匹配

这里有一处 TODO，下面还有一处 TODO，都会被改样式。
普通文字不受影响。

// ── 2. 正则匹配：把 #a1b2c3 这样的色值直接渲染成色块 ───────
#show regex("#[0-9a-fA-F]{3,6}"): it => box(
  fill: rgb(it.text),
  inset: 2pt,
  outset: 2pt,
  radius: 2pt,
  text(fill: white, it),
)

= 示例：正则匹配

主色 \#1b6ac9，辅助色 \#2e7d32，强调色 \#8e24aa。

// ── 3. 元素选择器 + 任意变换：所有一级标题变蓝 ─────────────
#show heading.where(level: 1): it => block(
  above: 1.6em,
  below: 0.8em,
  text(fill: rgb("#1b6ac9"), it.body),
)

// ── 4. show-set：只改某类元素的默认参数，不动内容 ──────────
#show heading: set block(above: 1.4em, below: 0.7em)
#show heading: set text(weight: "bold")

// ── 5. 标签匹配：只对打了 <warn> 标签的元素生效 ─────────────
#show <warn>: it => block(
  fill: rgb("#fff8e1"),
  stroke: (left: 3pt + rgb("#f0a020")),
  inset: 8pt,
  radius: 4pt,
  it,
)

= 示例：标签匹配

#block[这条提示块打了 warn 标签，所以被套上了黄色样式。] <warn>

普通的 #box[没有标签的块] 不会被重写。

// ── 6. 内容替换：字符串直接换成另一段内容 ──────────────────
#show "Typst": [*Typst*（排版语言）]

= 示例：内容替换

Typst 写起来像标记语言，用起来像脚本语言。

// ── 7. 作用域：规则只影响它所在块里的内容 ──────────────────
#let file-name(body) = [
  #show ".typ": text.with(fill: rgb("#2e7d32"))
  文件名：#body
]

= 示例：局部作用域

#file-name[chapter1.typ]

块外不受影响：chapter1.typ 保持原样。

// ── 8. 字符串匹配：把"注意："替换成红色加粗 ────────────────
#show "注意：": text.with(fill: rgb("#d32f2f"), weight: "bold")

= 示例：红色提醒

注意：这是一条红色加粗的提示。

// ── 9. 整篇文档模板（常见写法，仅示意）────────────────────
//
// #show: doc => {
//   set page(margin: 2cm)
//   set text(font: "Noto Serif CJK SC", size: 11pt)
//   show heading: set text(fill: rgb("#1b6ac9"))
//   doc
// }
