// 由 learning/context_state.md 转换生成（Pandoc 转 Typst 后套用 template/template.typ 的样式）
#import "template/template.typ": *
#show: template

= Typst 的 `state` 与 `context` 机制
#blockquote[
一句话印象：`context` 让代码"#strong[等到排版时再求值]"，`state`
是在文档流里#strong[按顺序读写的小状态]。
两者共同解决"值要排版后才知道"的问题（页码、总页数、计数、跨页续表、交叉引用）。
]

回顾 `process.typ`：Typst
先把源码#strong[求值]成内容树，再#strong[排版]成页面。求值阶段不知道页码和位置，所以凡是依赖排版结果的信息，都必须由
`context` 延迟到排版阶段读取。

== 1. `context`：把表达式推迟到排版时求值
语法：`#context 表达式`，最常用的是 `#context [...]` 内容块。

```typ
#set page(width: 12cm, height: auto)

当前是第 #context here().page() 页。
```

#strong[不加 `context` 会直接报错]（Typst 0.15.1 实测）：

```typ
// #counter(page).display()
// error: can only be used when context is known
// hint: try wrapping this in a `context` expression
```

`context` 里可以访问的东西：

#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  [能力], [写法], [说明],
  [当前位置],
  [`here()`],
  [返回 `location`，`here().page()` 拿页码，也可传给 `.at(loc)`],
  [计数器],
  [`counter(page).display()` / `.get()`],
  [当前页码、标题编号等],
  [状态值],
  [`s.get()` / `s.at(here())` / `s.final()`],
  [见下文 `state`],
  [内省查询],
  [`query(heading).len()`],
  [查询全文元素（带位置信息）],
  [当前样式],
  [`text.size`、`text.fill` 等],
  [读取该位置生效的样式值],
)
]

```typ
= 一级标题

#context [全文共 #query(heading.where(level: 1)).len() 个一级标题，当前正文宽度约 #text.size。]
```

#blockquote[
注意：`counter.display()`、`query()`、`state.get()`
这类函数都#strong[依赖上下文]，写在 `context`
外面会编译报错，而不是悄悄给你错误的值。
]

== 2. `state`：文档流中的可变状态
普通 `let` 变量是绑定的、不可重新赋值；`state`
是#strong[随文档流顺序演进]的值。

```typ
// 创建（注册）一个状态：key + 初始值
#let s = state("count", 0)

#context s.get()        // 0

#s.update(1)            // 在文档流的这个位置执行更新
#context s.get()        // 1

#s.update(n => n + 5)   // 闭包：基于旧值更新
#context s.get()        // 6

#context s.final()      // 最终值（执行完文档中所有更新后的值）
```

#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  [操作], [说明], [是否依赖 `context`],
  [`state("key", init)`],
  [创建状态，返回状态值；同一 key 在全文档指向同一个状态],
  [否],
  [`s.update(v)` / `s.update(f)`],
  [产生一个"更新动作"的内容；#strong[该内容出现在文档流中时才生效]],
  [否],
  [`s.get()`],
  [读取#strong[当前文档位置]的状态值（此前已发生的更新）],
  [是],
  [`s.at(loc)`],
  [读取指定位置处的状态值（常配 `here()` 或标签位置）],
  [是],
  [`s.final()`],
  [读取整篇文档#strong[全部更新之后]的最终值],
  [是],
)
]

几条关键规则：

+ #strong[更新按文档流顺序生效]：`update` 写在后面，前面的 `get()`
  就看不到它。
+ #strong[`update`
  返回的是内容，必须放进文档流]；只在代码里算出来没放进去，不会生效。
+ `s` 用 `let` 声明即可（如
  `#let s = state("count", 0)`），不需要把创建本身写进正文；真正触发副作用的是
  `.update(...)`。
+ 状态值变化会导致排版重新迭代，所以 `.get()`
  的位置得到的是"这一轮排版中它所在位置"的结果，通常多轮后稳定。

== 3. 经典组合：跨页表格的"续表"
仓库里 `cookbook/table1.typ` 正是 `state` + `context` 的典型用法：

```typ
#let table-continue = state("table-continue", false)

// 放在 table.header 里，表头跨页重复
#context if table-continue.get() {
  [续表]
} else {
  table-continue.update(true)
  []
}
```

执行逻辑：

+ 第一次渲染表头时，状态是 `false` → 走 `else`：把状态更新为
  `true`，输出空内容（首页不显示"续表"）；
+ 表格跨页、表头被重复放置时，文档流中已经发生了 `update(true)` →
  `get()` 返回 `true` → 输出"续表"。

`cookbook/table1.typ` 里的 `#set page(height: 7cm)`
就是用来强制跨页测试的（正式使用会删掉那行）。

== 4. `state` 与 `counter` 的关系
`counter` 可以看成专门化的状态：同样依赖 `context`
读取，但额外支持自动编号和显示格式。

```typ
#set heading(numbering: "1.")

= 标题

#context counter(heading).get()       // 当前标题计数值
#context counter(page).display()      // 按页码格式显示
```

- 标题、列表等在排版时自动调用 `step()`；也可手动
  `#counter(heading).step()`。
- `counter(heading)` 这种内置 counter 与 `state` 一样按文档流顺序更新。

== 5. 底层原理：为什么都依赖排版迭代
结合 `process.typ` 的流程：

- #strong[求值阶段]：`context` 表达式被保留为"待定"，不立即算；
- #strong[排版阶段]：`typst-realize`
  按文档流逐段实现内容，此时才知道当前位置、样式、计数器与内省数据，于是求值
  `context` 并处理 `state` 更新；
- #strong[迭代收敛]：目录、总页数、页码引用、`query`
  等结果影响布局时，用上一轮的结果再排一轮，直到内省数据稳定（通常 2
  轮，有上限，不收敛会警告）。

所以它#strong[不是响应式框架]：没有订阅、没有监听器，只是"线性文档流 +
多轮排版"的确定性机制。

== 6. 常见误区
#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [误区], [实际情况],
  [直接在正文写 `#counter(page).display()`],
  [编译报错，必须包在 `#context [...]` 里],
  [认为 `state` 像全局变量随时可读最新值],
  [`get()` 按当前位置读；看全文结果用 `final()`],
  [在 `let` 里调用 `update` 就以为生效],
  [`update` 返回的内容必须出现在文档流中才执行],
  [把 `#let x = state("k", 0)` 当成普通赋值],
  [它创建的是状态引用，不进入正文也不显示],
  [用外部可变变量/文件 IO 做"记账"],
  [Typst 文档求值应保持确定性，跨页状态交给 `state`],
  [在循环里大量 `query` / `context`],
  [可能增加排版迭代与计算量，能缓存的值先算好],
)
]

== 7. 快查
```typ
// 读环境
#context here().page()
#context text.size
#context counter(page).display()
#context query(heading).len()

// 读状态（全部要 context）
#let s = state("key", 初始值)
#context s.get()
#context s.at(here())
#context s.final()

// 写状态（放进正文调用）
#s.update(新值)
#s.update(旧值 => 基于旧值计算的新值)
```
