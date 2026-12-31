// 由 learning/counter.md 转换生成（Pandoc 转 Typst 后套用 template/template.typ 的样式）
#import "template/template.typ": *
#show: template

= Typst 的计数器（counter）机制
#blockquote[
一句话印象：#strong[counter 是专门用来编号的
state]——按文档流自动或手动递增，保存多级数字（如 `(1, 2)`），
支持格式化显示与交叉位置读取，供标题、图、表、公式、页码和自定义元素使用。
]

== 1. 它和 `state` 的关系
- `state`：存任意值（字符串、字典、content……），手动 `.update()`。
- `counter`：存#strong[数字数组]（层级计数），额外支持 `.step()`
  递增、`.display()` 格式化显示，并能与元素的 `numbering` 自动联动。
- 二者读取都依赖排版内省，所以 `.get()` / `.at()` / `.final()` /
  `.display()` 都#strong[必须包在 `context` 里]（实测在 `context`
  外调用报错 `can only be used when context is known`）。
- 写操作（`.step()` /
  `.update()`）返回的是一段"动作内容"，#strong[必须出现在文档流中才生效]（实测
  `#let _ = c.step()` 不生效，直接写 `#c.step()` 才生效）。

== 2. 内置计数器
Typst 0.15.1 实测可用的内置计数器：

#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  [表达式], [自动递增时机], [实测初值/行为],
  [`counter(page)`],
  [每分一页自动 +1，由分页器管理],
  [`get()` 返回 `(1,)`；可用 `.update(n)` 改页码],
  [`counter(heading)`],
  [标题在#strong[开启 `numbering`] 时按层级自动递增],
  [多级 `(1, 1)`；未设 numbering 时保持 `(0,)`],
  [`counter(figure)`],
  [`figure` 默认带编号，每个 figure 自动 +1],
  [`(1,)` ✅ 无论是否显式设置],
  [`counter(footnote)`],
  [脚注默认编号，每个脚注自动 +1],
  [`(1,)`],
  [`counter(math.equation)`],
  [#strong[开启 `set math.equation(numbering: ...)`] 后每个公式自动 +1],
  [开启后 `(2,)`；未开启为 `(0,)`],
)
]

关键点：

+ #strong[内置计数器用元素函数作
  key]：`counter(page)`、`counter(heading)`、`counter(figure)`、`counter(footnote)`、`counter(math.equation)`。
+ #strong[字符串 key 是另一套独立计数器]：实测 `counter("figure").get()`
  返回 `(0,)`，与 `counter(figure)` 互不相干——不要写成
  `counter("heading")` 去读标题计数。
+ 开启自动编号的常见写法：

```typ
#set heading(numbering: "1.1")
#set figure(numbering: "1")
#set math.equation(numbering: "(1)")
```

#block[
#set enum(numbering: "1.", start: 4)
+ `figure` / `footnote` 默认即编号；`heading` / `math.equation` 必须先设
  `numbering` 才会自动 `step`。
]

```typ
#set heading(numbering: "1.1")

= 第一章
== 第一节

#context [当前标题计数：#counter(heading).get()]   // 渲染为 (1, 1)
```

== 3. 基本用法：读、写、格式化
=== 3.1 读取（全部依赖 `context`）
```typ
#set page(width: 12cm, height: auto)
#set heading(numbering: "1.")
= 第一章 <h1>
= 第二章 <h2>

#context [
  当前标题计数：#counter(heading).get()          // (2,)
  第一章处的值：#counter(heading).at(<h1>)       // (1,)
  文档结束时的值：#counter(heading).final()      // (2,)
]
```

#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  [方法], [作用], [备注],
  [`.get()`],
  [当前位置的计数值],
  [返回数组，如 `(2,)`],
  [`.at(loc)`],
  [指定位置处的计数值],
  [可传 `here()` 或标签 `<h1>`],
  [`.final()`],
  [全文所有更新后的最终值],
  [无需参数],
  [`.display(...)`],
  [格式化显示计数],
  [见下节],
)
]

=== 3.2 写入（不需要 `context`，但要放进文档流）
```typ
#let c = counter("items")

#c.step()                  // 末级 +1
#c.update(10)              // 直接设为 10
#c.update(n => n + 5)      // 闭包：基于旧值更新 → 15
#c.step(level: 2)          // 多级计数：在第二级 +1

#context [
  get: #c.get() \
  display: #c.display() \
  format: #c.display("001") \
  both: #c.display(both: true) \
  final: #c.final()
]
```

- 计数器值始终是#strong[数组]（多级编号）：`update(5)` 后
  `step(level: 2)` 实测得到 `(5, 1)`。
- `update` 同时支持"值"和"旧值 \=\> 新值"闭包（实测有效）。
- `#c.step()` 的位置决定它在此前还是此后的 `context`
  中可见：计数器同样按#strong[文档流顺序]演进。
- 重置计数器：`#c.update(0)` 或 `#c.update((0,))`。

=== 3.3 显示与编号格式：`display`
```typ
#let c = counter("k")
#c.update(3)
#context [both: #c.display(both: true) / normal: #c.display()]
#c.update(7)
#context [later both: #c.display(both: true)]
```

实测输出：`both: 3.7 / normal: 3`，之后 `later both: 7.7`。

- `both: true` 显示 #strong[当前位置值.最终值]（例如
  `3.7`），适合页眉统计。
- 格式参数是#strong[位置参数]：`.display("001")`（值为 10 时输出
  `0010`）、`.display((n, ..) => ...)` 自定义格式化函数（实测
  `n => str(n * 2)` 可用）。
- #strong[0.15.1 实测注意]：写成关键字参数 `.display(numbering: "001")`
  会报 `unexpected argument: numbering`。

== 4. 新增自定义计数器
=== 4.1 最小写法
```typ
#let item-count = counter("items")

#item-count.step()                 // 记一次
要点一：#context item-count.display("要点 1")

#item-count.step()
要点二：#context item-count.display("要点 1")
```

- 用#strong[字符串 key] 创建新计数器；同一 key
  在整个文档中共享同一个计数器。
- 计数、显示都由你手动控制；`display("要点 1")` 中的 `1`
  是数字占位符，会替换为当前计数。
- 用代码块/函数封装可复用：

```typ
#let example(body) = {
  counter("example").step()
  block(stroke: 0.5pt, inset: 6pt, radius: 2pt)[
    #context counter("example").display("例 1") #body
  ]
}

#example[第一个例子]   // 例 1 第一个例子
#example[第二个例子]   // 例 2 第二个例子
```

（该写法已在 Typst 0.15.1 实测渲染为"例 1 / 例 2"。）

=== 4.2 常见配套做法
- #strong[重置计数]：新章节重新编号时 `#counter("example").update(0)`。
- #strong[跨文件计数]：`counter("example")` 在任意被 `import` /
  `include` 的文件里用同一字符串 key 即可共享（计数器按 key
  全文档唯一）。
- #strong[读取特定元素处的计数值]：给元素打标签后用
  `counter("kind").at(<label>)`。
- #strong[在 `context` 与 `state` 间选择]：要编号/格式化就用
  `counter`；要存任意业务值用 `state`。

== 5. 底层机制
结合 `process.typ` 与 `context_state.typ`：

+ 计数器本质是带编号能力的#strong[内省状态]：`.step()` / `.update()`
  在排版流中按顺序写入，元素自动编号（heading/figure/footnote/math.equation）由排版器在实现元素时自动触发。
+ `.get()` / `.at()` / `.final()` / `.display()`
  读取当前或指定位置的内省结果，因此必须延迟到排版阶段，用 `context`
  包裹。
+ 多级编号（如 `1.1.1`）、页码总页数、`@`
  引用编号都依赖排版后的计数，排版可能多迭代一轮直到稳定。

== 6. 常见误区
#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [误区], [实际情况],
  [用 `counter("heading")` 读标题计数],
  [内置计数器要用元素函数 `counter(heading)`；字符串 key
  是独立的自定义计数器（实测返回 `(0,)`）],
  [没设 `numbering` 就期望 heading 计数自动增加],
  [不开 numbering 时 `counter(heading)` 保持 `(0,)`；`math.equation`
  同理],
  [在正文外直接 `#counter(page).get()`],
  [报 `can only be used when context is known`，要包在
  `#context [...]`],
  [`#let x = c.step()` 以为计数已加],
  [写操作返回的内容必须出现在文档流中才生效],
  [`.display(numbering: "001")`],
  [0.15.1 位置参数才有效：`.display("001")`],
  [以为 `update` 只能传常量],
  [也支持 `n => n + 1` 闭包],
  [计数器可以跨文档持久化],
  [计数器只在当前编译文档内有效，跨文档用外部数据传递],
)
]

== 7. 快查
```typ
// 内置计数器（元素函数作 key）
counter(page)
counter(heading)
counter(figure)
counter(footnote)
counter(math.equation)

// 自定义计数器（字符串 key）
#let c = counter("my-counter")

// 写（放进文档流）
#c.step()
#c.step(level: 2)
#c.update(10)
#c.update(n => n + 5)

// 读（都要 context）
#context c.get()
#context c.at(<label>)
#context c.final()
#context c.display()              // 默认格式
#context c.display("001")         // 补零
#context c.display(both: true)    // 当前位置值.最终值
#context c.display(n => str(n))   // 自定义函数

// 让内置元素自动编号
#set heading(numbering: "1.1")
#set figure(numbering: "1")
#set math.equation(numbering: "(1)")
```
