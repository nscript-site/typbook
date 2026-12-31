// 由 learning/query.md 转换生成（Pandoc 转 Typst 后套用 template/template.typ 的样式）
#import "template/template.typ": *
#show: template

= Typst 的 `label`、`metadata` 与 `query` 机制
#blockquote[
一句话印象：#strong[label] 给元素起名字，#strong[metadata]
往文档里藏数据，#strong[query] 在排版阶段按名字/类型把元素找回来。
三者都依赖排版阶段的内省（introspector，见 `process.typ`），也常和
`context` 搭配（见 `context_state.typ`）。
]

== 1. 三者总览
#align(center)[#table(
  columns: 5,
  align: (col, row) => (auto,auto,auto,auto,auto,).at(col),
  inset: 6pt,
  [机制], [是什么], [怎么写], [怎么读], [典型用途],
  [`label`（标签）],
  [元素的名字],
  [`<intro>`（标记模式）/ `label("intro")`（代码）],
  [`@intro`、`#ref(<intro>)`、`query(<intro>)`、`show <intro>:`],
  [交叉引用、定向 show 规则],
  [`metadata`（元数据）],
  [不可见的数据元素],
  [`#metadata(任意值) <标签>`],
  [`query(<标签>).first().value`],
  [模板配置、文档级元信息、给外部工具传数据],
  [`query`（查询）],
  [按选择器遍历全文元素],
  [`query(选择器)`],
  [只能在 `context` 中或 CLI/`eval` 中调用],
  [统计、自定义目录、按条件渲染],
)
]

== 2. `label`：标签与交叉引用
=== 2.1 写法
```typ
// 标记模式：<name> 紧跟在元素后面，给它贴上标签
= 引言 <intro>

#figure(rect(width: 2cm, height: 1cm), caption: [示例图]) <fig>

// 代码模式：用 label("name")，作用同 <name>
= 另一节
#label("other")
```

- 标签附着在#strong[前一个元素]上，本身不产生任何可见内容。
- 标签应保持唯一，重复会让引用和查询出现歧义。

=== 2.2 引用：`@label` 与 `#ref(...)`
```typ
#set page(width: 12cm, height: auto)
#set text(lang: "zh")              // 让默认补充文字本地化
#set heading(numbering: "1.")

= 引言 <intro>

如 @intro 所示，也可以自定义补充文字：#ref(<intro>, supplement: [节])。

#figure(rect(width: 2cm, height: 1cm), caption: [示例图]) <fig>
如 @fig 所示。
```

- `@intro` 是 `#ref(<intro>)` 的语法糖。
- 引用会渲染成#strong[编号 + 补充文字]（例如“第 1 节”“图 1”）。
- 目标必须#strong[可编号]：带 `numbering` 的标题、`figure` 等。
  - 标题没设 `numbering` 就写 `@intro`
    会报错：`cannot reference heading without numbering`（并提示加
    `#set heading(numbering: ...)`）。
  - 给普通 `block` 或 `metadata` 打标签再 `@`
    引用也会报错：`cannot reference block` /
    `cannot reference metadata`。
- 中文本地化：`#set text(lang: "zh")` 后默认补充文字变为中文；也可用
  `supplement:` 参数单独指定。

=== 2.3 定向 show 规则
标签还能作为 show 规则的选择器，只改造带该标签的元素（示例见
`cookbook/show1.typ`）：

```typ
#show <warn>: it => block(fill: rgb("#fff8e1"), inset: 8pt, it)

#block[这条提示会被套上黄色样式。] <warn>
```

== 3. `metadata`：把任意值藏进文档
`#metadata(value)` 生成一个#strong[不可见]的元素，可携带任意 Typst
值（字符串、数组、字典、内容……），也可打标签方便查询。

```typ
#metadata((title: "季度报告", author: "张三", version: 2)) <meta>
```

=== 3.1 读取
只能在 `context` 里通过 `query` 取回：

```typ
#context [
  标题：#query(<meta>).first().value.title \
  全部元数据：#query(metadata).len() 个 \
  所在页：#query(<meta>).first().location().page()
]
```

- `metadata` 元素暴露两个关键成员：`.value`（你存的值）和
  `.location()`（排版后的位置）。
- `query(metadata)` 不带标签，可一次拿到文档中所有 metadata。

=== 3.2 把元数据变成可见内容
配合 `show` 规则，可以在不写重复内容的情况下渲染数据（#strong[show
规则必须写在 metadata 之前]，否则对它不生效——`show` 只影响后面的内容）：

```typ
#show <meta>: it => strong[#it.value.title · v#it.value.version]

#metadata((title: "季度报告", version: 2)) <meta>
```

=== 3.3 用外部工具读取
`typst query` 子命令可把结果输出为 JSON（Typst 0.15.1
中它已提示弃用，推荐用 `typst eval`):

```bash
# 旧写法（仍可用，会打印 deprecated 警告）
typst query report.typ "<meta>" --field value --one

# 新写法：在文档上下文中求值
typst eval 'query(<meta>).first().value' --in report.typ
# 输出：{"title":"季度报告","version":2}
```

适合让构建脚本、模板生成器、编辑器等外部工具从 `.typ` 里读取结构化数据。

== 4. `query`：按选择器检索文档元素
`query(selector)`
返回#strong[匹配的元素数组]（按文档顺序），每个元素都带 `.location()`
和各自的字段。

#blockquote[
`query` 依赖排版内省，因此#strong[必须在 `context` 中使用]；在 `context`
外直接调用会报错 `can only be used when context is known`。CLI 的
`typst eval 'query(...)' --in file.typ` 会自动提供上下文。
]

=== 4.1 选择器
```typ
#context [
  // 1) 按元素类型
  #query(heading).len()

  // 2) 按字段过滤（.where）
  #query(heading.where(level: 1)).len()
  #query(figure.where(kind: table)).len()

  // 3) 按标签
  #query(<intro>).first().body

  // 4) 组合选择器
  #query(selector(heading).or(metadata)).len()
]
```

#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [选择器写法], [含义],
  [`heading`、`figure`、`metadata`、`table`…],
  [该类型的所有元素],
  [`heading.where(level: 1)`],
  [满足字段条件的元素],
  [`<intro>`],
  [带该标签的元素],
  [`selector(a).or(b)`],
  [并集（实测可用）],
)
]

=== 4.2 元素字段示例
#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [元素], [常用字段],
  [`heading`],
  [`.level`、`.body`、`.location()`],
  [`figure`],
  [`.kind`、`.caption`、`.body`、`.location()`],
  [`metadata`],
  [`.value`、`.location()`],
  [`table`],
  [`.columns`、`.children`、`.location()`],
)
]

=== 4.3 完整示例：用 metadata + query 做文档信息
```typ
#set page(width: 12cm, height: auto)
#set text(lang: "zh")
#set heading(numbering: "1.")

// 先声明渲染规则，再放入数据
#show <meta>: it => strong[#it.value.title · v#it.value.version]
#metadata((title: "季度报告", author: "张三", version: 2)) <meta>

= 引言 <intro>

参见 @intro。

#context [
  作者：#query(<meta>).first().value.author \
  标题列表：#query(heading).map(h => h.body).join("、")
]
```

要点：

- `query` 看到的是#strong[整篇文档]（前文、后文都能查到），所以能生成目录、统计、索引；
- 查到的元素暂时只是内容树中的元素，其字段直接取用，位置用 `.location()`；
- 因为结果可能影响布局，排版可能多迭代一轮直到稳定（见 `process.typ`）。

== 5. 与内省、`context` 的关系
- 排版阶段 `typst-realize` 收集所有带标签/可查询元素及其位置，构成
  #strong[introspector]；
- `@引用`、`query`、`outline()`、`counter`、`state` 都是内省的消费者；
- `query` 结果依赖最终布局，所以必须在 `context`
  中求值，并在多轮排版中收敛。

== 6. 常见误区
#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [误区], [实际情况],
  [`@intro` 引用了没有编号的标题],
  [报错 `cannot reference heading without numbering`，先
  `#set heading(numbering: ...)`],
  [给 `block` / `metadata` 打标签后用 `@` 引用],
  [报错 `cannot reference block` /
  `cannot reference metadata`；这类元素只能用 `query` / `show`],
  [`show <meta>` 写在 `#metadata` 后面],
  [不生效：show 规则只影响其后的内容，要先写规则再放数据],
  [在正文外直接 `#query(...)`],
  [报错，必须包在 `#context [...]` 里],
  [把 `metadata` 当可见内容],
  [它默认不可见；要么 `show` 渲染，要么 `query` 读取],
  [期望 `@` 引用显示“页码”等特殊形式],
  [默认显示编号+补充文字，可用 `#ref(<label>, supplement: [...])` 调整],
)
]

== 7. 快查
```typ
// 标签
= 标题 <intro>
#label("other")

// 引用
@intro
#ref(<intro>)
#ref(<intro>, supplement: [节])

// 元数据
#metadata((title: "报告", n: 3)) <meta>
#context query(<meta>).first().value.title

// 用 show 把元数据渲染出来（规则在前）
#show <meta>: it => [#it.value.title]

// 查询
#context query(heading.where(level: 1))
#context query(<intro>).first().body
#context query(selector(heading).or(metadata)).len()
```
