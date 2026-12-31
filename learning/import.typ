// 由 learning/import.md 转换生成（Pandoc 转 Typst 后套用 template/template.typ 的样式）
#import "template/template.typ": *
#show: template

= Typst 的 `import` 与 `include` 机制
#blockquote[
一句话印象：#strong[每个 `.typ` 文件都是一个独立模块]； `import`
把别的模块里的#strong[定义]取过来用，`include`
把别的文件的#strong[内容]嵌到当前位置。
两者都只做"编译期引用"，不是运行时加载。
]

== 1. 核心模型：文件即模块，作用域互相隔离
- 每个 `.typ` 文件拥有#strong[独立的作用域]，文件内部写的
  `#let`、`#set`、`#show` 默认只影响本文件。
- 文件之间#strong[不会自动共享]任何变量或样式，必须显式
  `import`（取名）或 `include`（取内容）。
- 路径解析规则：
  - 相对路径（`"lib.typ"`、`"chapters/ch1.typ"`）相对于#strong[当前文件所在目录]；
  - 以 `/`
    开头的路径相对于#strong[项目根目录]（默认是主文件所在目录，可用
    `--root` 指定）；
  - 不能越出项目根目录。

实测结论（Typst 0.15.1）：

#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [关系], [是否可见 / 生效],
  [被 `include` 的文件访问主文件的变量],
  [否，报 `unknown variable`],
  [主文件访问被 `include` 文件里的 `#let`],
  [否，报 `unknown variable`（要用 `import`）],
  [被 `include` 文件里的 `#set` 样式],
  [只作用于它自己的内容，不污染主文件],
  [被 `import` 模块里的 `#set` 样式],
  [不作用于导入方],
  [循环导入（A import B，B import A）],
  [报错 `cyclic import`],
)
]

== 2. `include`：把内容嵌进来
```typ
// main.typ
#set page(width: 12cm, height: auto)

前文。
#include "chapters/ch1.typ"
后文。
```

- `include "path"`
  会#strong[求值并嵌入]目标文件的可见内容，位置就在调用处。
- 被包含文件里的 `#set` / `#show`
  规则只作用于它自己产生的内容，不会影响周围正文（实测：被包含文件设蓝色，主文件
  `前文。` `后文。` 仍是黑色）。
- `include` 是表达式，结果是一段 #strong[content]，可以存起来再用：

```typ
#let chapter = include "chapters/ch1.typ"
#chapter
```

- `include` 不会导入任何名字：若想使用被包含文件里的函数或变量，需要另外
  `import`。
- 被包含文件与主文件变量互不可见（各自独立求值）。
- 通常用于 `.typ`；实测对 `.txt` 也会按 Typst
  标记解析后嵌入，纯数据请改用 `json()` / `csv()` / `read()`。

== 3. `import`：引入定义（函数、变量、模块）
=== 3.1 六种写法
```typ
// 1) 具名导入
#import "lib.typ": answer, greet

// 2) 重命名
#import "lib.typ": answer as ans

// 3) 全部导入
#import "lib.typ": *

// 4) 作为命名空间导入
#import "lib.typ" as L
#L.answer

// 5) 不写冒号：默认绑定为文件名（去掉扩展名）
#import "lib.typ"
#lib.answer

// 6) 从包导入（Typst Universe，带版本号）
#import "@preview/tablex:0.0.8": tablex
```

`lib.typ` 示例：

```typ
// lib.typ
#let answer = 42
#let greet(name) = [你好，#name！]
正文内容（import 时不会被渲染）。
```

```typ
#import "lib.typ": answer, greet
#answer / #greet[Typst]   // 42 / 你好，Typst！
```

- `import`
  只引入#strong[定义]，#strong[不产生任何可见内容]（模块文件的正文不会出现在文档里）；想要内容用
  `include`。
- 导入的函数可以直接当元素函数用（`#greet[Typst]`，末尾内容块作参数）。
- `import`
  写在哪个作用域就只在哪个作用域有效；写在文件顶层则全文件可用。
- #strong[`import` 是语句，不是值表达式]：`#let m = import "lib.typ"`
  得到的是 `none`，后续 `m.answer` 会报
  `cannot access fields on type none`；要命名空间请用
  `#import "lib.typ" as m`。

=== 3.2 关于"私有"命名
以下划线开头的定义（如
`#let _secret = ...`）仅是一种团队命名约定；#strong[Typst
不会阻止导入]（实测 `#import "lib.typ": *` 与具名导入都能拿到
`_secret`）。不要依赖下划线做访问控制。

=== 3.3 包（Package）导入
```typ
#import "@preview/cetz:0.3.1"
#import "@preview/tablex:0.0.8": tablex
```

- 包名格式 `@命名空间/包名:版本号`；官方生态命名空间为 `preview`（Typst
  Universe）。
- 包由 `World` 在编译时解析：首次使用时下载并缓存到本地（可用
  `--package-path`、`--package-cache-path` 调整路径）。
- `#import` 后包名绑定或按需导入其中导出项，用法与本地模块一致。

== 4. `import` vs `include` 对照
#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  [维度], [`import`], [`include`],
  [目的],
  [取定义（函数、变量、模块）],
  [取内容（渲染结果）],
  [是否产生可见输出],
  [否],
  [是，嵌入当前位置],
  [名称是否泄漏到当前文件],
  [是（按导入项）],
  [否（被包含文件的定义不进入当前作用域）],
  [被引用文件能否看到当前文件变量],
  [否],
  [否],
  [被引用文件的 `set`/`show` 是否影响当前文件],
  [否],
  [否，只影响它自己的内容],
  [返回/绑定结果],
  [绑定名字或命名空间],
  [一段 `content` 值],
  [典型用途],
  [模板库、工具函数、包],
  [章节正文、附录文件],
)
]

两者经常配合：#strong[主文件用 `import` 拿模板函数，用 `include`
拼章节]。

== 5. 典型多文件项目
```text
project/
├── main.typ          主文件：导入模板、包含章节
├── template.typ      模板模块：定义 project 函数
└── chapters/
    └── ch1.typ       章节正文
```

```typ
// template.typ
#let project(title: none, body) = {
  set page(width: 12cm, height: auto, margin: 2cm)
  set text(lang: "zh")
  align(center, text(size: 18pt, weight: "bold", title))
  v(1em)
  body
}
```

```typ
// chapters/ch1.typ
= 第一章

这是第一章正文。
```

```typ
// main.typ
#import "template.typ": project
#show: project.with(title: [我的文档])

#include "chapters/ch1.typ"
```

说明：

- `#show: project.with(title: [...])` 把整个文档交给模板函数包装；模板函数需要让 `body` 作为剩下的位置参数接收文档（`title: none, body` 这种写法可直接工作）。
- 模板函数里写 `set` / `show` 只影响 `body` 包裹的文档内容，不会影响别处。
- 章节文件可以单独运行预览，因为它不依赖主文件的变量。

== 6. 常见误区
#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  [误区], [实际情况],
  [`#include` 之后就能用被包含文件里的函数],
  [不能，名字互不可见；需要 `#import`],
  [被包含文件里能直接读到主文件的 `let` 变量],
  [不能，报 `unknown variable`],
  [被包含文件的 `#set text(red)` 会把主文件也染红],
  [不会，样式只作用于它自己的内容],
  [`#let m = import "lib.typ"` 拿到模块对象],
  [`import` 是语句，结果是 `none`；用 `#import "lib.typ" as m`],
  [下划线开头的定义是私有的],
  [Typst 不强制私有，`*` 也能导入],
  [互相 `import` 两个文件],
  [报 `cyclic import`，重构拆分公共模块],
  [用 `import` 读取 JSON/CSV 数据],
  [数据文件用 `json()` / `csv()` / `read()`，`import`/`include` 面向
  `.typ` 模块],
  [模块里的正文会随 `import` 出现在文档里],
  [不会；只有 `include` 才会嵌入内容],
)
]

== 7. 快查
```typ
// 引入定义（不产生内容）
#import "lib.typ": foo, bar
#import "lib.typ": foo as baz, *
#import "lib.typ" as lib
#import "lib.typ"                 // 绑定为 lib
#import "@preview/pkg:0.1.0": *

// 嵌入内容（产生内容）
#include "chapter.typ"
#let c = include "chapter.typ"

// 路径
"chapters/ch1.typ"   // 相对当前文件
"/lib.typ"           // 相对项目根
```
