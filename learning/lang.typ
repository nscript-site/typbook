// 由 learning/lang.md 转换生成（Pandoc 转 Typst 后套用 template/template.typ 的样式）
#import "template/template.typ": *
#show: template

= Typst 语言特征入门总览
#blockquote[
给初学者的一句话印象：#strong[Typst
是一门"把排版当成写代码，但写代码像写文档"的脚本语言]。
它用统一、现代的语法取代了 LaTeX
的宏展开，编译极快、报错友好，文档内容、样式、逻辑三者可以自然分离。
]

== 1. 核心心智模型：三种模式
Typst
最关键的设定是#strong[同一份源码里有三种模式]，靠符号切换，而不是靠环境嵌套：

#align(center)[#table(
  columns: 4,
  align: (col, row) => (auto,auto,auto,auto,).at(col),
  inset: 6pt,
  [模式], [进入方式], [用途], [示例],
  [标记模式（markup）],
  [默认],
  [写正文、标题、列表],
  [`= 标题`、`- 列表项`],
  [代码模式（code）],
  [`#` 开头],
  [表达式、函数调用、逻辑],
  [`#let x = 1`、`#strong[强调]`],
  [数学模式（math）],
  [`$...$`],
  [公式],
  [`$x^2 + y^2 = z^2$`],
)
]

理解这条就理解了 Typst 的一半：

```typ
// 标记模式直接写文字
你好，这是一段正文。

// # 切换到代码模式，调用函数、做计算
#let name = "Typst"
共 #(1 + 2) 个字符。

// [] 是"内容块"，可以当作一等值传递
#strong[加粗内容]

// 函数末尾可直接跟内容块，省去括号
#emph[斜体内容]
```

还有一个贯穿全语言的概念：#strong[内容（content）本身就是值]。文字、段落、表格都是可以放进变量、拼接、运算的数据。

```typ
#let intro = [这是内容块，]
#let body = [它可以在代码里拼接。]
#intro + #body
```

== 2. 声明式样式：`set` / `show`
Typst 不用样式表，而用两条规则来"改默认行为"：

- #strong[`set` 规则]：修改某类元素的默认参数，作用域内生效。
- #strong[`show`
  规则]：把匹配到的内容#strong[转换]成别的内容（重写、加壳、条件处理）。

```typ
// set：让所有文字变大、标题变蓝
#set text(size: 12pt)
#show heading: set text(blue)

// show：把"注意："替换成红色加粗
#show "注意：": strong

// show-set：对某类元素只改一个属性
#show link: set text(underline: false)
```

样式规则是#strong[按作用域生效]的，写在某个块里只影响那个块——这让"局部样式"非常自然，不用像
LaTeX 那样和全局宏搏斗。

== 3. 真正的脚本能力：函数、控制流、数据结构
Typst 不是"带点宏的标记语言"，而是一门完整的脚本语言：

```typ
// 变量与函数
#let double(n) = n * 2
#let greet(who) = [你好，#who！]

// 变量可以修改：用 = / +=（修改语句要写在代码块里）
#let count = 0
#{ count += 1 }
#count   // 1

// 条件与循环
#let items = ("苹果", "香蕉", "橘子")
- #for i in items [#i]

// if / else 直接产出内容
#if items.len() > 2 [有很多水果] else [水果不多]

// 数组、字典、范围
#let scores = (alice: 90, bob: 85)
#let total = range(1, 5).sum()
```

#strong[`let` 定义的变量可以修改]（Typst 0.15.1
实测）：用 `=` 重新赋值或用 `+=` 等复合赋值，类型也可以改变。修改语句要写在代码模式里，例如
`#{ x += 1 }` 或 `#(x += 1)`；在标记模式直接写 `#x += 1` 只会把 `+= 1`
当作普通文字输出。在块内修改会影响外层变量，而在块内再次 `#let`
同名变量只是遮蔽（shadowing），不影响外层。注意：函数内不能修改外部变量（会报错
`variables from outside the function are read-only and cannot be modified`）；需要跨页、跨元素累积的状态仍应使用
`state`（见下一节）。

常用数据结构：`int`、`float`、`str`、`bool`、`array`（元组式）、`dictionary`、`content`、`function`、`none`、以及单位类型（`length`、`angle`、`ratio`、`color`、`fraction`）。展开运算符
`..` 可以把数组/字典展开成参数：

```typ
#let make-row(i) = ([#i], [项目 #i])
#table(columns: 2, ..range(5).map(make-row).flatten())
```

这带来的直接好处是：#strong[生成的文档、批量排版的数据表格，都是普通逻辑写出来的]，不需要额外的模板语言或外部脚本。

#strong[类型判断用 `type(x)`]：它返回一个类型值，可直接用 `==` 与 `int`、`float`、`str`、`bool`、`array`、`dictionary`、`content`、`function` 等比较（`type(1) == int` 为 `true`）：

```typ
#let check(v) = if type(v) == int [整数] else if type(v) == str [字符串] else [其他类型]
#check(1) / #check("a") / #check(1.5)

#let x = 42
#if type(x) == int [x 是整数] else [x 不是整数]
```

判断空值不要写 `type(x) == none`（实测不成立），应直接写 `x == none`；调试时可用 `repr(x)` 查看带引号和结构的值；类型转换用 `int("42")`、`float("3.5")`、`str(42)`（`bool` 没有构造函数，`str(none)` 会报错）；需要断言类型时可写 `assert.eq(type(x), int)`。

== 4. 状态与上下文：跨页面/跨元素的能力
这是 Typst 相比"纯函数式"更进阶的一层，也是它的特色：

- #strong[`context`]：读取"当前所处环境"的信息（当前页码、计数值、有效样式、可用宽度等）。
- #strong[`state`]：你自定义的可变状态，在文档流中读写，可以跨页、跨元素。

```typ
// 读上下文：当前页数
#context [当前第 #counter(page).display() 页]

// 自定义状态：实现"续表"
#let continued = state("continued", false)
#context if continued.get() { [续表] } else { continued.update(true) }
```

（仓库 `cookbook/table1.typ` 就是 state
的典型应用：判断表格是否跨页，并在续表重复表头。）

== 5. 数学模式是一等公民
公式不是"外部插件"，而是语言内建的第四种语法风格：

```typ
行内公式 $a + b = c$，块级公式：

$ sum_(i=1)^n i = (n(n+1))/2 $

$ mat(
  1, 2;
  3, 4;
) $
```

数学模式有自己的符号体系和函数（`frac`、`sqrt`、`sum`、`lim`、`vec`
等），写公式几乎不用记反斜杠命令。

== 6. 文档模型：标签、引用、图表
和其他功能一样，交叉引用也是语言内置的：

```typ
#figure(
  image("chart.png", width: 60%),
  caption: [趋势图],
) <fig-trend>

如 @fig-trend 所示……

#bibliography("refs.bib")
```

`<label>` 打标签、`@label` 引用、`#figure`
自动编号，逻辑统一、不依赖外部宏包。

== 7. 模块与包生态
```typ
// 导入本地模块
#import "utils.typ": helper

// 从包仓库导入（@preview 指官方 Universe 生态）
#import "@preview/cetz:0.3.1"

// 引入整个文件内容
#include "chapter1.typ"
```

- 包通过 Typst Universe 分发，命名带版本 `@preview/包名:版本号`。
- 同一语法既能写文档也能写可复用的库函数。

== 8. 和 LaTeX 的直观对比
#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  [维度], [LaTeX], [Typst],
  [语法],
  [宏展开、`\命令{参数}`],
  [统一函数调用 `#func(args)[content]`],
  [内容与逻辑],
  [难分离，常靠技巧],
  [内容块是值，天然可组合],
  [编译速度],
  [秒级～数十秒],
  [毫秒级增量编译],
  [报错信息],
  [晦涩、常指向 `.sty`],
  [指向源码，带提示],
  [样式系统],
  [宏包/`\renewcommand`],
  [`set` / `show` 规则，作用域清晰],
  [数学],
  [`\frac{a}{b}`],
  [`$(a/b)$`，更像手写],
  [脚本能力],
  [弱（需 LuaTeX 等）],
  [正是语言本体的一部分],
)
]

== 9. 初学者最容易踩的 5 个点
+ #strong[`=` 在标记模式是标题，`==` 才是比较]；赋值用 `#let`。
+ #strong[代码要加 `#`]：`#if`、`#let`、`#for` 都是代码模式入口，`[ ]`
  里又回到标记模式。
+ #strong[内容块 `[...]` 是值]：想"先算再拼"，就把片段存进变量再 `+`。
+ #strong[`set` 改默认、`show` 做替换]，二者都只在本作用域内生效。
+ #strong[要读页码/计数/样式，必须包
  `#context`]，否则拿到的是"编译时"而非"排版时"的值。

== 10. 建议的学习路径
+ 先写纯标记：标题、列表、强调、段落。
+ 学会 `#let` 与内容块，让文档"活"起来。
+ 掌握 `set` / `show` 做局部样式。
+ 用 `for` + 数组批量生成内容（表格、列表）。
+ 学数学模式写公式。
+ 最后接触 `context` / `state`，解决跨页、页眉页脚、续表这类问题。

掌握以上六层，就足以覆盖日常文档 90% 的场景；其余（自定义元素函数、复杂
show 规则、包开发）都是这套模型的自然延伸。
