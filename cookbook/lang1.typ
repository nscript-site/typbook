// Typst 语言示例合集（对应 learning/lang.typ）
//
// 预览：typst compile cookbook/lang1.typ lang1.pdf
//       typst compile cookbook/lang1.typ "preview-{p}.png" --format png
//
// 本文件既是说明也是可直接运行的代码：每一节先讲要点，再给真实会渲染的示例。
// 章节与 learning/lang.typ 对应：
//   1. 三种模式（标记 / 代码 / 数学）
//   2. 内容块是值
//   3. 变量、函数、控制流与数据结构
//   4. 样式规则 set / show
//   5. 数学模式
//   6. 标签、引用与图表
//   7. context 与 state
//   8. 模块与包（写法示意）

// ── 页面与基础排版 ───────────────────────────────────────────
#set page(width: 15cm, height: auto, margin: 1.6cm)
#set text(font: "Noto Serif SC", size: 10.5pt, lang: "zh", cjk-latin-spacing: auto)
#set par(justify: true, leading: 0.9em, spacing: 1.1em)
#show raw: set text(font: "DejaVu Sans Mono", size: 8.5pt)
#set table(stroke: 0.5pt + rgb("#c9ced6"), inset: (x: 6pt, y: 4pt))
#set table.hline(stroke: 0.8pt + rgb("#8892a0"))

#let accent = rgb("#1b6ac9")

// 标题样式统一用 Noto Sans SC，一级标题用强调色
#show heading.where(level: 1): it => block(
  above: 1.5em,
  below: 0.7em,
  text(font: "Noto Sans SC", size: 14pt, weight: "bold", fill: accent, it.body),
)
#show heading.where(level: 2): it => block(
  above: 1.1em,
  below: 0.5em,
  text(font: "Noto Sans SC", size: 11.5pt, weight: "bold", fill: rgb("#333333"), it.body),
)

// ── 1. 三种模式 ──────────────────────────────────────────────
= 1. 三种模式：靠符号切换

标记模式（默认）：直接写正文，`= 标题`、`- 列表`、`*强调*` 都是标记语法。

代码模式以 `#` 开头：共 #(1 + 2) 个字符；"Typst" 有 #("Typst".len()) 个字母；
也可以用函数设置样式：#text(fill: rgb("#2e7d32"))[这段是绿色文字]。

数学模式用 `$...$` 进入：行内 $a^2 + b^2 = c^2$，块级公式单独放一行：

$ sum_(i=1)^n i = (n(n+1))/2 $

一个表达式里可以混用三种模式——`#` 后面接 `[...]` 时，方括号里又回到标记模式：

#let who = "Typst"
你好，#strong[#who]，共 #(who.len()) 个字母。

// ── 2. 内容块是值 ───────────────────────────────────────────
= 2. 内容块是值

`[...]` 产生的是内容（content），可以存进变量、用 `+` 拼接、作为参数传递：

#let intro = [这是内容块，]
#let tail = [它可以在代码里拼接。]
#intro + tail

内容也是函数的返回值。下面定义一个带默认参数的小组件：

#let tag(body, color: rgb("#1b6ac9")) = box(
  fill: color.lighten(80%),
  stroke: 0.6pt + color,
  inset: (x: 5pt, y: 2pt),
  radius: 2pt,
  text(fill: color, weight: "bold", body),
)

三个标签：#tag("新功能") #tag("修复", color: rgb("#2e7d32")) #tag("注意", color: rgb("#d32f2f"))

命名参数没写时用默认值；`#tag(body)` 末尾的内容块直接绑定到最后一个位置参数 `body`。

// ── 3. 变量、函数、控制流与数据结构 ─────────────────────────
= 3. 变量、函数、控制流与数据结构

== 3.1 变量与函数

#let double(n) = n * 2
#let greet(who) = [你好，#who！]

- `double(21)` → #double(21)
- `greet("Typst")` → #greet("Typst")
- 定义变量用 `#let`，比较相等用 `==`

`let` 定义的变量可以修改：用 `=` 重新赋值，或用 `+=` 等复合赋值。
注意修改要写在代码模式里（标记中直接写 `#x += 1` 会把 `+= 1` 当成普通文字）：

#let x = 3
#{ x += 2 }
x 现在是 #x。

#let msg = "旧值"
#{ msg = "新值" }
msg 现在是 #msg。

变量类型也可以改变：

#let v = 1
#{ v = "变成了字符串" }
v 现在是 #v。

块内修改会影响外层；在块里用 `#let` 重新声明同名变量则是遮蔽（shadowing），外层不变：

#let n = 1
#{
  n = n + 10
  [块内赋值后 n = #n；]
}
块外 n = #n（被改成了 11）。

#let m = 1
#{
  let m = 99
  [块内遮蔽后 m = #m；]
}
块外 m = #m（仍是 1）。

函数可以修改自己的参数和局部变量，但不能修改外部变量：

#let inc(p) = { p += 1; p }

- `inc(5)` → #inc(5)（参数是局部副本）
- 函数内改外部变量会报错：`variables from outside the function are read-only and cannot be modified`

== 3.2 条件与循环

`if / else` 直接产出内容：

#let fruits = ("苹果", "香蕉", "橘子")
#let count = fruits.len()
#if count > 2 [水果很多（#count 种）] else [水果不多]

`for` 遍历数组；在代码块里 `[ ... ]` 内仍是标记模式，可以生成列表：

#for f in fruits [
  - #f
]

`while` 需要可变变量时，写在代码块 `{ ... }` 里：

#{
  let n = 1
  while n <= 3 {
    [第 #n 次；]
    n += 1
  }
}

== 3.3 数组、字典与常用方法

#let scores = (alice: 90, bob: 85, carol: 92)

- 字典取值：`scores.at("alice")` → #scores.at("alice")
- 成员个数：`scores.len()` → #scores.len()
- 分数总和：`scores.values().sum()` → #scores.values().sum()
- 范围求和：`range(1, 5).sum()` → #range(1, 5).sum()（即 1+2+3+4）
- 筛选：`(1, 2, 3, 4).filter(x => calc.even(x))` → #(1, 2, 3, 4).filter(x => calc.even(x))

字典的循环输出：

#for (name, score) in scores [
  - #name：#score 分
]

== 3.4 字符串与展开运算符

#let s = "Typst"

- 长度：`s.len()` → #s.len()
- 大写：`upper(s)` → #upper(s)
- 拆分再拼接：`"a,b,c".split(",").join(" | ")` → #("a,b,c".split(",").join(" | "))
- 拼接用 `+`：#("T" + "yp" + "st")

`..` 把数组/字典展开成参数，适合批量生成表格行：

#let row(i) = ([#i], [项目 #i], [#(i * 10)])

#table(
  columns: 3,
  [编号], [名称], [值],
  ..range(1, 4).map(row).flatten(),
)

// ── 4. 样式规则：set / show ─────────────────────────────────
= 4. 样式规则：set 与 show

`set` 修改某类元素的默认参数，只在本作用域内生效：

#[
  #set text(fill: rgb("#2e7d32"))
  这个块里设置了文字为绿色，块外不受影响。
]

块外文字恢复默认颜色。

`show` 匹配内容并替换/重写，同样只影响后面的内容：

#show "TODO": strong
下面两处 TODO 都会被加粗（规则必须写在被匹配内容之前）。

也可以用 `show` 做局部替换（规则写在代码块里，只影响该块）：

#{
  show "注意": text.with(fill: rgb("#d32f2f"), weight: "bold")
  [这块里的 注意 二字会变红加粗。]
}

块外的 注意 二字保持原样。

// ── 5. 数学模式 ─────────────────────────────────────────────
= 5. 数学模式

行内公式 $a^2 + b^2 = c^2$ 直接写在句子里。

块级公式：

$ sum_(i=1)^n i = (n(n+1))/2 $

$ mat(1, 2; 3, 4) quad sqrt(x^2 + y^2) $

常用函数：`frac(a, b)`、`sqrt(x)`、`sum_(i=1)^n`、`mat(...)`、`vec(...)`，写起来接近手写。

// ── 6. 标签、引用与图表 ─────────────────────────────────────
= 6. 标签、引用与图表

给元素打上 `<label>` 标签，正文里用 `@label` 引用，编号由 Typst 自动维护：

#figure(
  rect(
    width: 5cm,
    height: 2.2cm,
    fill: rgb("#e3f2fd"),
    stroke: 0.8pt + accent,
    radius: 3pt,
  ),
  caption: [用绘图原语画的占位图],
) <fig-demo>

如 @fig-demo 所示，标签出现在元素之后，引用时自动带上编号。

// ── 7. context 与 state ─────────────────────────────────────
= 7. context 与 state

页码、计数这类"排版后才知道"的值，必须用 `context` 在排版阶段读取：

#context [当前位于第 #counter(page).display() 页。]

`state` 是自定义的可变状态，按文档流顺序读写。下面用一个状态给内容自动编号：

#let mark-counter = state("mark-counter", 0)

#let marked(body) = {
  mark-counter.update(n => n + 1)
  context [标记 #mark-counter.get()：#body]
}

#marked[第一处]　#marked[第二处]　#marked[第三处]

`update` 返回的是"更新动作"，它出现在文档流中才生效；`get()` 读取的是当前位置的值。

// ── 8. 模块与包 ─────────────────────────────────────────────
= 8. 模块与包（写法示意）

文件内的 `import` / `include` 写法如下（这里放在代码块里，避免找不到外部文件）：

```typ
// 导入本地模块中的指定定义或全部
#import "utils.typ": helper, *
#import "utils.typ" as utils

// 从 Typst Universe 安装并导入包
#import "@preview/cetz:0.3.1": canvas, draw

// 嵌入另一个文件的内容（相当于把文件内容抄进来）
#include "chapter1.typ"
```

- 包通过 Typst Universe 分发，命名格式为 `@preview/包名:版本号`。
- `import` 只取定义、不产生内容；`include` 会把文件内容嵌入当前文档。

// ── 9. 初学者常见坑 ─────────────────────────────────────────
= 9. 初学者常见坑

+ `=` 在标记模式是标题，比较相等用 `==`；赋值用 `#let`。
+ 代码要加 `#`：`#if`、`#let`、`#for` 都是代码模式入口，`[ ]` 里又回到标记模式。
+ 内容块 `[...]` 是值，想"先算再拼"就存进变量再 `+`。
+ `set` 改默认、`show` 做替换，二者都只在本作用域生效。
+ 读页码、计数、样式要包 `#context`，否则拿到的不是排版时的值。
