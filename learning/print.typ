// 由 learning/print.md 转换生成（Pandoc 转 Typst 后套用 template/template.typ 的样式）
#import "template/template.typ": *
#show: template

= 用 Typst 排版中文印刷书籍 / 杂志的注意事项
#blockquote[
一句话印象：Typst 能直接排出#strong[印刷可用]的 PDF，但它不是印前软件；
排版阶段把#strong[颜色（CMYK）、出血、字体、分辨率]设对，分色预检、裁切线、PDF/X
转换交给印前工具或印厂完成。
]

本文所有标注"实测"的结论均在 Typst 0.15.1
下验证过。文中专业名词（CMYK、出血、DPI 等）在最后的第 11
节有通俗解释，初读可先看第 0 节。

== 0. 印刷入门：先建立三个直觉
初次接触印刷排版，先把这三件事想明白，后面的要求就都顺理成章了：

+ #strong[屏幕是"光"，印刷是"墨"]
  手机/显示器用红、绿、蓝三束光叠加出颜色（RGB），越加越亮；印刷是在白纸上叠印青、品红、黄、黑四种油墨（CMYK），越叠越深。很多屏幕上的鲜艳颜色印不出来，所以印刷文件要直接用
  CMYK 指定颜色（见第 2 节）。

+ #strong[排版和"印前"是两件事]
  你负责把内容按#strong[成品尺寸]排好并导出
  PDF；印厂/印前人员还会做：拼版（把多页拼到一张大版上）→ 制版 → 印刷 →
  折页/装订 → 裁切。为了裁切偏移时不露白边，页面边缘的图案要往外多留
  3mm（#strong[出血]）；为了装订后文字不被订口吃掉，左右页的内外侧页边距要镜像（#strong[订口]）。Typst
  负责把版式做成 PDF，裁切线、PDF/X 转换、分色预检则交给印前软件（见第 7
  节）。

+ #strong["看着清楚"不等于"印得清楚"] 字号用 `pt`（磅），页面用
  `mm`（毫米），图片清晰度用
  `PPI/DPI`（每英寸多少像素点）衡量。图片分辨率不够，印出来会发虚、锯齿；屏幕截图、网页图片通常不达标。具体要求见第
  6 节。

明白这三点后，下面的清单就不再是"死规定"，而是有因有果的注意事项。

== 1. 先记住 10 条
+ #strong[所有颜色用 `cmyk()` 定义]，别用 `rgb()` / 十六进制 /
  内置命名色；默认黑色在 PDF 里是 ICCBased RGB，不是 CMYK（实测）。
+ 正文黑用#strong[单色黑
  K100]（`cmyk(0%, 0%, 0%, 100%)`），大面积深色用#strong[复黑]并控制总墨量（TAC）。
+ `cmyk()` 参数是#strong[比例/百分比]（`0%`、`1.0`），不能写整数
  `1`（会报 `expected ratio`）。
+ 页面加#strong[出血
  3mm]（`page(bleed: 3mm)`），裁切线/角线需印前补（Typst 不自动生成）。
+ 字体名以 `typst fonts` 列表为准；写错会警告 `unknown font family`
  并静默回退。
+ 确认字体授权允许#strong[嵌入与商业印刷]；Typst 默认子集嵌入字体。
+ 图片分辨率：照片/位图 ≥ 300 PPI（精细印刷 350 PPI，日常口语常称 300
  DPI）；位图线稿 ≥ 1200 PPI；优先矢量；#strong[图片颜色需按印厂 ICC 转
  CMYK]。详细要求见第 6 节。
+ `--pdf-standard` 支持 PDF 1.4–2.0、PDF/A、PDF/UA-1，#strong[不支持
  PDF/X]；印厂要 PDF/X 时用 Acrobat Preflight / Ghostscript 等转换。
+ 避免大片透明、阴影、混合模式、复杂渐变；必须用时在印前拼合（flatten）并打样。
+ #strong[屏幕/PNG 预览不能用来校色]，以数码打样/蓝纸为准。

== 2. 颜色：CMYK 工作流（核心）
=== 2.1 为什么必须 CMYK
#strong[先理解两个颜色系统]：屏幕用红、绿、蓝三束光混合显示颜色（RGB，加色），网页/截图里常见的
`#1b6ac9` 这种十六进制色值就是 RGB
颜色；印刷用青（C）、品红（M）、黄（Y）、黑（K）四色油墨在白纸上叠印（CMYK，减色）。两者的色域不同——很多屏幕上的鲜艳颜色印不出来，而且印刷成本按色版计算。

如果排版时用 RGB，印厂或软件只能"猜"着转成
CMYK，结果不可控：品牌色偏色、黑字变成四色黑导致套印虚边、深色总墨量超标粘脏等。所以#strong[从源头就按
CMYK 指定颜色]，印厂拿到就能直接制版。

#strong[再理解两个"黑"]： -
#strong[单色黑（K100）]：只用黑版印，边缘清晰，适合正文小字和细线； -
#strong[复黑（rich black）]：在黑版之外再加 C/M/Y
成分，黑得更浓更实，适合大面积深色底，但总墨量高，必须控制（见 2.2
的"总墨量"）。

=== 2.2 正确写法
```typ
// 定义统一的印刷色板（全部用 cmyk）
#let ink  = cmyk(0%, 0%, 0%, 100%)        // 正文单色黑 K100
#let gray = cmyk(0%, 0%, 0%, 50%)          // 灰阶用 K 百分比，不用 RGB 灰
#let rich = cmyk(60%, 40%, 40%, 100%)      // 深色底/大色块复黑（示例，按印厂建议调整）
#let brand = cmyk(100%, 80%, 0%, 0%)       // 品牌色

#set text(fill: ink)                       // 全局正文填色改成 K100

#rect(fill: brand, stroke: none)[品牌色块]
#rect(fill: rich, stroke: none)[深色块]
```

要点：

- `cmyk(c, m, y, k)` 接受 `0%`–`100%` 或 `0.0`–`1.0` 的 ratio；实测写
  `cmyk(0, 0, 0, 1)` 报错 `expected ratio, found integer`。
- #strong[必须显式设置文字/图形/页面填充为 cmyk 颜色]：
  - 实测未设置 `fill` 的默认文字在 PDF 内容流里写成
    `/c0 cs 0 scn`（ICCBased sRGB 色）；
  - 显式 `cmyk(0%, 0%, 0%, 100%)` 写成 DeviceCMYK 操作符 `0 0 0 1 k`；
  - 显式 `rgb("#ff0000")` 写成 ICCBased sRGB。
    也就是说：只要有一处用了默认黑或 `rgb()`，最终 PDF 就是 CMYK 与 RGB
    混排，印前还得再转。
- 内置名字颜色（`red`、`black` 等）不要用；统一用你自己定义的 cmyk
  变量。
- 反白字：白字用 `fill: none` 或
  `cmyk(0%, 0%, 0%, 0%)`（视印厂/拼版要求），避免反白细字过细过小。
- #strong[灰度]：`cmyk(0%, 0%, 0%, 50%)` 这样只调
  K，印刷时是单色黑网，比 RGB 灰更干净。
- #strong[复黑与总墨量（TAC）]：大面积黑色/深色底若只用 K100
  印出来会发灰、不实，常用复黑（如 C60 M40 Y40 K100 之类），但 C+M+Y+K
  总和要符合印厂与纸张要求（铜版纸等常见约
  300%–340%，具体按印厂）；#strong[小字、细线仍用 K100
  单色黑]，避免四色套印不准出现彩边。
- #strong[专色/烫金/UV/压凹]：Typst
  没有专色（Separation/spot）API，也不输出工艺层；这类工艺需在印前软件中单独建专色版并在稿件上标注。

#figure(
  box(width: 160mm, height: 76mm, {
    dlabel(8mm, 2mm, [四色油墨], weight: "bold", size: 7.5pt)
    let inks = (
      ("C 青", cmyk(100%, 0%, 0%, 0%)),
      ("M 品红", cmyk(0%, 100%, 0%, 0%)),
      ("Y 黄", cmyk(0%, 0%, 100%, 0%)),
      ("K 黑", cmyk(0%, 0%, 0%, 100%)),
    )
    for (i, (name, col)) in inks.enumerate() {
      let x = 8mm + i * 38mm
      place(top + left, dx: x, dy: 7mm, rect(width: 30mm, height: 11mm, fill: col, stroke: 0.4pt + cmyk(0%, 0%, 0%, 53%)))
      dlabel(x, 19.5mm, [#name 100%], size: 7pt, fill: cmyk(0%, 0%, 0%, 73%))
    }

    dlabel(8mm, 28mm, [常见配色与总墨量（TAC = C+M+Y+K）], weight: "bold", size: 7.5pt)
    let samples = (
      ("单色黑 K100", "正文小字 · TAC 100%", cmyk(0%, 0%, 0%, 100%)),
      ("品牌色 C100 M80", "色块/线条 · TAC 180%", cmyk(100%, 80%, 0%, 0%)),
      ("复黑 C60 M40 Y40 K100", "大面积底色 · TAC 240%", cmyk(60%, 40%, 40%, 100%)),
    )
    for (i, (title, sub, col)) in samples.enumerate() {
      let x = 8mm + i * 48mm
      place(top + left, dx: x, dy: 33mm, rect(width: 44mm, height: 9mm, fill: col, stroke: 0.4pt + cmyk(0%, 0%, 0%, 53%)))
      dlabel(x, 44.5mm, [#title], size: 7pt, weight: "bold", fill: cmyk(0%, 0%, 0%, 80%))
      dlabel(x, 49mm, [#sub], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 65%))
    }

    dlabel(8mm, 56mm, [复黑总墨量拆解：C60 + M40 + Y40 + K100 = 240%], weight: "bold", size: 7pt)
    let bx = 8mm
    let by = 62mm
    let bh = 5mm
    let unit = 0.30mm
    let parts = (
      ("C60", 60, cmyk(100%, 0%, 0%, 0%)),
      ("M40", 40, cmyk(0%, 100%, 0%, 0%)),
      ("Y40", 40, cmyk(0%, 0%, 100%, 0%)),
      ("K100", 100, cmyk(0%, 0%, 0%, 100%)),
    )
    place(top + left, dx: bx, dy: by, rect(width: 120mm, height: bh, fill: none, stroke: 0.4pt + cmyk(0%, 0%, 0%, 45%)))
    let acc = 0
    for (name, val, col) in parts {
      let ww = val * unit
      place(top + left, dx: bx + acc * unit, dy: by, rect(width: ww, height: bh, fill: col, stroke: 0.3pt + cmyk(0%, 0%, 0%, 73%)))
      acc += val
    }
    let x300 = bx + 300 * unit
    place(top + left, dx: x300, dy: by - 2mm, line(length: 9mm, angle: 90deg, stroke: 0.5pt + cmyk(0%, 0%, 0%, 65%)))
    dlabel(x300 + 1.5mm, 59.3mm, [300% 上限], size: 6.5pt, fill: cmyk(0%, 0%, 0%, 73%))
    dlabel(bx, 68.5mm, [0%], size: 6.5pt, fill: cmyk(0%, 0%, 0%, 73%))
    dlabel(bx + 240 * unit + 1mm, 68.5mm, [240%], size: 6.5pt, fill: cmyk(0%, 0%, 0%, 73%))
    dlabel(bx + 400 * unit - 8mm, 68.5mm, [400%], size: 6.5pt, fill: cmyk(0%, 0%, 0%, 73%))
  }),
  caption: [CMYK 四色、单色黑 / 品牌色 / 复黑，以及复黑总墨量（TAC）拆解示意],
  gap: 5pt,
)

=== 2.3 Typst 色彩管理能力边界
- 实测 Typst 0.15.1 导出的 PDF 中：CMYK 色是 #strong[DeviceCMYK]，RGB
  色是 #strong[ICCBased（sRGB）]；没有印厂级的输出意图（Output
  Intent）、没有 ICC 色彩转换、没有分色预检，也不支持 PDF/X
  标准（`--pdf-standard` 列表只有 PDF 1.4–2.0、PDF/A 系列、PDF/UA-1）。
- 因此建议：
  + 排版时所有可定义的颜色用 `cmyk()`（包括黑、灰、背景）；
  + 位图在图像软件里按印厂提供的 ICC 转成 CMYK
    后再放入，或由印前统一处理；
  + 最终用 Acrobat Pro Preflight / Ghostscript 等检查并转成印厂要求的
    PDF/X-1a、PDF/X-4 等，再打样确认。

== 3. 页面尺寸、出血与装订
=== 3.1 开本
#strong[开本]指一张全张印刷纸被裁切成多少页（如 32 开、16
开），不同开本对应不同的#strong[成品尺寸]——也就是书页裁切完成后的实际大小；页面上排版的
`width`/`height` 只填成品尺寸，出血是由 `bleed`
额外加出去的。成品尺寸由印厂开料决定，常见（成品尺寸，mm）：

#align(center)[#table(
  columns: 4,
  align: (col, row) => (auto,auto,auto,auto,).at(col),
  inset: 6pt,
  table.header([开本], [尺寸], [开本], [尺寸]),
  [32 开],
  [130 × 184],
  [大 32 开],
  [140 × 203],
  [16 开],
  [185 × 260],
  [大 16 开],
  [210 × 285],
  [A5],
  [148 × 210],
  [B5],
  [176 × 250],
)
]

Typst 里直接指定：

```typ
#set page(width: 140mm, height: 203mm)
```

=== 3.2 出血与裁切
#strong[出血]是让靠近页边的底色/图片越过成品边缘、向外多排一圈（常见
3mm），防止印刷裁切有偏差时边上露出白边；#strong[裁切线（角线）]是印在页面外侧、告诉印厂沿哪里裁切的短标记。

```typ
#set page(
  width: 140mm,
  height: 203mm,
  bleed: 3mm,                 // 四边各 3mm 出血（具体问印厂，常见 3mm）
  margin: (inside: 22mm, outside: 16mm, top: 20mm, bottom: 18mm),
)
```

实测 Typst 0.15.1 行为（`bleed: 3mm`）：

- 页面 MediaBox \= 成品尺寸 + 四边出血（如成品 100×60mm → MediaBox
  106×66mm）；
- 写入 TrimBox \= 成品范围（偏移 3mm）；
- #strong[没有]单独生成
  BleedBox/CropBox/ArtBox，也#strong[不自动绘制裁切线/角线]；裁切线需印前拼版软件或外部工具添加；
- 导出的 PDF
  页面尺寸（MediaBox）比成品大，这是正常的，但交付时请和印厂确认"含出血页"要求。

#figure(
  box(width: 160mm, height: 88mm, {
    let tx = 28mm
    let ty = 10mm
    let tw = 44mm
    let th = 62mm
    let bl = 2.5mm
    place(top + left, dx: tx - bl, dy: ty - bl, rect(width: tw + 2 * bl, height: th + 2 * bl, fill: cmyk(0%, 0%, 0%, 7%), stroke: (paint: cmyk(0%, 0%, 0%, 57%), thickness: 0.5pt, dash: "dashed")))
    place(top + left, dx: tx, dy: ty, rect(width: tw, height: th, fill: cmyk(0%, 0%, 0%, 0%), stroke: 0.7pt + cmyk(0%, 0%, 0%, 80%)))

    let cx = tx + 6.9mm
    let cy = ty + 6.7mm
    let cw = tw - 6.9mm - 5mm
    let ch = th - 6.7mm - 5.5mm
    place(top + left, dx: cx, dy: cy, rect(width: cw, height: ch, fill: none, stroke: (paint: cmyk(0%, 0%, 0%, 33%), thickness: 0.5pt, dash: "dashed")))
    for i in range(1, 6) {
      place(top + left, dx: cx + 2mm, dy: cy + i * 7.5mm, line(length: cw - 4mm, angle: 0deg, stroke: 0.4pt + cmyk(0%, 0%, 0%, 24%)))
    }
    dlabel(cx + 12.5mm, cy + ch / 2 - 2mm, [版心], size: 7pt, fill: cmyk(0%, 0%, 0%, 61%))

    dlabel(tx + 11.5mm, ty + 2.2mm, [天头], size: 6pt, fill: cmyk(0%, 0%, 0%, 57%))
    dlabel(tx + 11.5mm, ty + th - 4.4mm, [地脚], size: 6pt, fill: cmyk(0%, 0%, 0%, 57%))
    dlabel(tx + 1.1mm, ty + 27mm, [订口], size: 6pt, fill: cmyk(0%, 0%, 0%, 57%))
    dlabel(tx + tw - 4.9mm, ty + 27mm, [切口], size: 5.6pt, fill: cmyk(0%, 0%, 0%, 57%))

    let crop = cmyk(0%, 0%, 0%, 76%)
    let g = 2.8mm
    let l = 3mm
    for (px, sx) in ((tx, -1), (tx + tw, 1)) {
      for (py, sy) in ((ty, -1), (ty + th, 1)) {
        place(top + left, line(start: (px + sx * g, py), end: (px + sx * (g + l), py), stroke: 0.45pt + crop))
        place(top + left, line(start: (px, py + sy * g), end: (px, py + sy * (g + l)), stroke: 0.45pt + crop))
      }
    }

    // 右侧标注
    place(top + left, dx: 75mm, dy: 8.8mm, line(length: 9mm, angle: 0deg, stroke: 0.45pt + cmyk(0%, 0%, 0%, 53%)))
    dlabel(86mm, 6.6mm, [MediaBox], weight: "bold", size: 7.5pt, fill: cmyk(0%, 0%, 0%, 84%))
    dlabel(86mm, 11.2mm, [含出血的外框 = 成品 + 四边出血], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 67%))

    place(top + left, dx: 72mm, dy: 23mm, line(length: 12mm, angle: 0deg, stroke: 0.45pt + cmyk(0%, 0%, 0%, 53%)))
    dlabel(86mm, 20.8mm, [TrimBox：成品 140 × 203 mm], weight: "bold", size: 7.5pt, fill: cmyk(0%, 0%, 0%, 84%))
    dlabel(86mm, 25.4mm, [裁切后的书页大小，裁切线以它为准], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 67%))

    place(top + left, dx: 73.2mm, dy: 36mm, line(length: 10.8mm, angle: 0deg, stroke: 0.45pt + cmyk(0%, 0%, 0%, 53%)))
    dlabel(86mm, 33.8mm, [出血 3 mm], weight: "bold", size: 7.5pt, fill: cmyk(0%, 0%, 0%, 84%))
    dlabel(86mm, 38.4mm, [底色/图片向外延伸的区域（四边）], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 67%))

    place(top + left, dx: 69.5mm, dy: 48mm, line(length: 14.5mm, angle: 0deg, stroke: 0.45pt + cmyk(0%, 0%, 0%, 53%)))
    dlabel(86mm, 45.8mm, [版心（正文区）], weight: "bold", size: 7.5pt, fill: cmyk(0%, 0%, 0%, 84%))
    dlabel(86mm, 50.4mm, [四周留白天头/地脚/订口/切口], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 67%))

    dlabel(28mm, 78.5mm, [四角短线 = 裁切线 / 角线（Typst 不自动生成，需印前添加）], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 71%))
    dlabel(28mm, 83mm, [本图为奇数页示意：订口 inside 在左，切口 outside 在右], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 71%))
  }),
  caption: [成品尺寸（TrimBox）、出血（MediaBox）、版心与裁切线示意],
  gap: 5pt,
)

=== 3.3 装订边与左右页镜像
书摊开时，靠装订线的一侧叫#strong[订口（内侧，inside）]，翻页一侧叫#strong[切口（外侧，outside）]；书合上后订口一侧的厚度就是#strong[书脊]（封面设计时需要按页数和纸张算出书脊宽度）。

```typ
#set page(margin: (inside: 22mm, outside: 16mm, top: 20mm, bottom: 18mm))
```

- 实测 `inside`/`outside` 会按页面奇偶自动镜像：奇数页 `inside`
  在左、偶数页 `inside` 在右，正好对应摊开书页的订口侧。
- 胶装/锁线胶装需要预留更大的#strong[订口]（内侧）边距；骑马订内侧边距可小些。具体数值问印厂，并按总页数（胶装通常
  4 的倍数/有最小页数要求）规划。
- 跨页大图/满版图要放到出血外，并注意不要绕过装订线把关键内容放订口太近。

#figure(
  box(width: 160mm, height: 86mm, {
    let py = 16mm
    let ph = 55mm
    // 左页：x 30..68；右页：x 68..106
    place(top + left, dx: 30mm, dy: py, rect(width: 5mm, height: ph, fill: cmyk(0%, 0%, 0%, 4%), stroke: none))
    place(top + left, dx: 60mm, dy: py, rect(width: 8mm, height: ph, fill: cmyk(0%, 0%, 0%, 11%), stroke: none))
    place(top + left, dx: 68mm, dy: py, rect(width: 8mm, height: ph, fill: cmyk(0%, 0%, 0%, 11%), stroke: none))
    place(top + left, dx: 101mm, dy: py, rect(width: 5mm, height: ph, fill: cmyk(0%, 0%, 0%, 4%), stroke: none))

    place(top + left, dx: 35mm, dy: 22mm, rect(width: 25mm, height: 43mm, fill: cmyk(0%, 0%, 0%, 0%), stroke: (paint: cmyk(0%, 0%, 0%, 33%), thickness: 0.5pt, dash: "dashed")))
    for i in range(1, 5) {
      place(top + left, dx: 37mm, dy: 22mm + i * 7.5mm, line(length: 21mm, angle: 0deg, stroke: 0.4pt + cmyk(0%, 0%, 0%, 24%)))
    }
    dlabel(45.2mm, 42mm, [版心], size: 6.5pt, fill: cmyk(0%, 0%, 0%, 57%))
    place(top + left, dx: 76mm, dy: 22mm, rect(width: 25mm, height: 43mm, fill: cmyk(0%, 0%, 0%, 0%), stroke: (paint: cmyk(0%, 0%, 0%, 33%), thickness: 0.5pt, dash: "dashed")))
    for i in range(1, 5) {
      place(top + left, dx: 78mm, dy: 22mm + i * 7.5mm, line(length: 21mm, angle: 0deg, stroke: 0.4pt + cmyk(0%, 0%, 0%, 24%)))
    }
    dlabel(86.2mm, 42mm, [版心], size: 6.5pt, fill: cmyk(0%, 0%, 0%, 57%))

    place(top + left, dx: 30mm, dy: py, rect(width: 38mm, height: ph, fill: none, stroke: 0.7pt + cmyk(0%, 0%, 0%, 80%)))
    place(top + left, dx: 68mm, dy: py, rect(width: 38mm, height: ph, fill: none, stroke: 0.7pt + cmyk(0%, 0%, 0%, 80%)))

    place(top + left, dx: 68mm, dy: 12mm, line(length: 63mm, angle: 90deg, stroke: (paint: cmyk(0%, 0%, 0%, 65%), thickness: 0.6pt, dash: "dashed")))
    dlabel(55mm, 3.5mm, [书脊 / 装订线], weight: "bold", size: 7.5pt, fill: cmyk(0%, 0%, 0%, 80%))

    dlabel(30mm, 9mm, [偶数页（左页）], size: 7pt, fill: cmyk(0%, 0%, 0%, 69%))
    dlabel(88mm, 9mm, [奇数页（右页）], size: 7pt, fill: cmyk(0%, 0%, 0%, 69%))

    dlabel(60.7mm, 41mm, [订口], size: 6.2pt, fill: cmyk(0%, 0%, 0%, 76%))
    dlabel(69.8mm, 41mm, [订口], size: 6.2pt, fill: cmyk(0%, 0%, 0%, 76%))
    dlabel(30.4mm, 41mm, [切口], size: 5.4pt, fill: cmyk(0%, 0%, 0%, 69%))
    dlabel(101.4mm, 41mm, [切口], size: 5.4pt, fill: cmyk(0%, 0%, 0%, 69%))

    dlabel(30mm, 76mm, [灰色带 = 订口（inside，靠书脊内侧）；白边 = 切口（outside，翻页外侧）], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 71%))
    dlabel(30mm, 80.5mm, [偶数页订口在右、奇数页订口在左 → 用 inside / outside 自动镜像], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 71%))
  }),
  caption: [双页展开：订口（inside）镜像与书脊位置示意],
  gap: 5pt,
)

== 4. 中文字体与中文排版
=== 4.1 字体选择与字体名
先解释四个和字体有关的词：

- #strong[字体嵌入（embed）]：把文档用到的字形数据写进 PDF
  里。否则印厂电脑上没装你的字体，打开 PDF
  会被替换成别的字体，版式就乱了。

- #strong[子集（subset）]：只嵌入文档里真正用到的那些字，文件体积更小。Typst
  默认就是子集嵌入。

- #strong[转曲（convert to
  outlines）]：把文字变成矢量图形路径，彻底不再依赖字体（有些印厂会要求"文字转曲"的
  PDF）。

- #strong[回退（fallback）]：指定字体里没有某个字（或字体名写错）时，Typst
  自动换别的字体来显示，可能导致字形不统一甚至缺字，所以指定字体后还要检查效果。

- 用 `typst fonts` 查#strong[精确族名]。实测本机可用的中文字体包括
  `Noto Serif SC`、`Noto Sans SC`、`FangSong`、`KaiTi`、`SimHei`、`NSimSun`、`Microsoft YaHei`
  等；写 `Noto Serif CJK SC` 会警告 `unknown font family`
  并回退（不同系统/安装方式族名可能不同，务必以 `typst fonts`
  输出为准）。

- 推荐#strong[思源宋体 / 思源黑体]（对应 Noto Serif SC / Noto Sans
  SC）：字重齐全、授权友好、覆盖广。

- 正文用宋体类、标题用黑体类是中文书的常见搭配：

```typ
#set text(font: "Noto Serif SC", size: 10.5pt, lang: "zh")
#show heading: set text(font: "Noto Sans SC")
```

- 项目自带字体可统一用 `--font-path`：

```bash
typst compile --font-path fonts/ main.typ book.pdf
```

- #strong[授权]：商用印刷必须确认字体许可允许嵌入 PDF
  与商业印刷（方正、汉仪等商业字体尤其注意；即便技术上能嵌入，也需有印刷授权）。
- #strong[嵌入]：Typst 导出 PDF 时默认#strong[子集嵌入]字体（实测 PDF
  为子集 CIDFontType2 +
  ToUnicode）；印厂一般要求"字体全部嵌入或转曲"，可用 Preflight 检查。
- #strong[缺字检查]：生僻字、异体字、繁体字、地名用字用所选字体可能无字形（会回退或用
  .notdef）；排版后要通读/工具检查缺字。

=== 4.2 中文段落与版式参数
```typ
#set text(
  font: "Noto Serif SC",
  size: 10.5pt,                    // 五号；小四为 12pt
  lang: "zh",                      // 按中文做本地化与断行处理
  fill: cmyk(0%, 0%, 0%, 100%),
  cjk-latin-spacing: auto,         // 中英文/数字混排自动间距
)
#set par(
  justify: true,                   // 两端对齐
  leading: 0.8em,                  // 行距，按开本/字号调
  first-line-indent: (amount: 2em, all: true),  // 每段首行缩进两字
)
```

要点与实测：

- `first-line-indent` 推荐 `(amount: 2em, all: true)`：普通写法 2em
  只缩进标题后首段等部分段落，`all: true`
  才会让#strong[每一段]都缩进两字；引文/题注可用
  `#par(first-line-indent: 0pt)[...]` 局部取消。
- `lang: "zh"`
  会启用中文本地化（如引用里的“图/章节”补充文字）与中文断行规则；配合
  `justify: true` 排中文正文。
- `cjk-latin-spacing: auto`
  控制中西文混排间距，实测可编译；是否开启/间距大小最终以校样为准。
- 节标题样式统一用 `show heading`
  重写；章标题可换黑体、字号加大、行距收一点。
- #strong[避头尾、标点挤压、竖排]：Typst
  自带基础的中文断行处理，但复杂标点挤压/专有禁则调整能力有限，#strong[竖排（直排）书籍目前没有完整支持]——竖排杂志/古籍类项目需要评估是否改用其他工具。
- 中文标点请直接输入全角标点（，。；：？！“”‘’《》——……），不要用半角标点代替。

=== 4.3 杂志分栏与页眉页脚
```typ
#columns(2, gutter: 8mm)[
  #set par(justify: true)
  杂志分栏正文……
]

#set page(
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

- `columns(n, gutter: ...)` 用于分栏；跨栏大图可用
  `place(top, float: true, span: 2 ...)` 一类布局（按实际版式调整）。
- 页眉页脚里用到页码/章节名时用 `context`（见 `context_state.typ`），并用
  `if` 控制首页或章首页不显示页眉。

== 5. 页码、目录与交叉引用
=== 5.1 前言罗马页码、正文从 1 开始
实测有效：在正文开始处重新设置页码格式并重置计数（`counter(page).update(1)`
会同步改变页脚/页眉看到的值）。

```typ
#set page(width: 140mm, height: 203mm, numbering: "i", number-align: center)
// 前言（罗马数字页码）
#pagebreak()

#set page(numbering: "1")
#counter(page).update(1)      // 正文从第 1 页重新计数
= 第一章
```

=== 5.2 目录与引用
```typ
#outline(title: [目录], indent: auto, depth: 2)
```

- `outline` 自动生成目录（基于 `heading` 标题，支持
  `depth`、`indent`、`title`）。
- 交叉引用用 `<label>` + `@label`（见 `query.typ`）；图表公式编号用
  `figure(numbering: ...)`、`set heading(numbering: ...)`；脚注
  `#footnote[...]`。
- 书籍类项目建议先定"章—节—小节"编号规则与图表编号规则，统一用
  `set`/`show` 控制，不要手动写死号码。

== 6. 图片、图形与分辨率（DPI/PPI 要求）
=== 6.1 先分清 DPI 和 PPI
- #strong[PPI（pixels per
  inch，每英寸像素数）]：描述#strong[图片本身]的细腻程度，等于"像素数 ÷
  印刷尺寸（英寸）"。例如一张 3000×2000 像素的照片放在 254mm 宽（即 10
  英寸）的位置，有效分辨率就是 300 PPI。
- #strong[DPI（dots per
  inch，每英寸点数）]：描述#strong[印刷机/扫描仪等设备]的点精度。日常口语里说的"图片要
  300 DPI"实际指的是 300 PPI；本文要求统一按"成品尺寸下的有效
  PPI"来理解（下面沿用大家习惯的 DPI 说法）。
- #strong[清晰度取决于最终放在页面上的尺寸]：同一张图放得越大，有效分辨率越低；在软件里把
  72dpi 的图"改成
  300dpi"，如果只是插值放大像素、没有增加真实细节，印出来照样会糊。

=== 6.2 各类图片的 DPI 要求（按成品尺寸下的有效分辨率）
#align(center)[#table(
  columns: 3,
  align: (col, row) => (auto,auto,auto,).at(col),
  inset: 6pt,
  table.header([内容], [建议分辨率], [说明]),
  [彩色/灰度照片、插画],
  [#strong[300–350 PPI]],
  [普通胶版纸书刊用 300；精细画册、铜版纸、高清图取 350],
  [黑白位图线稿、表格截图、扫描文字],
  [#strong[600–1200 PPI]],
  [二值边缘容易锯齿；能矢量化的优先矢量],
  [大面积满版背景图 / 跨页图],
  [#strong[300 PPI]],
  [不能因为面积大就降低要求],
  [报纸 / 新闻纸等粗网线印刷],
  [#strong[150–200 PPI]],
  [以印厂与纸张要求为准（纸张吸墨、网点粗）],
  [大幅面海报 / 喷绘],
  [#strong[100–150 PPI]],
  [按观看距离定：远观可更低，近看需更高],
  [二维码 / 条码],
  [矢量优先；位图 ≥ 600 PPI],
  [注意留静区，并按实际成品大小测试扫码],
)
]

#blockquote[
经验关系：图像 PPI 通常取印刷#strong[加网线数（LPI）的 2
倍左右]。例如胶印 150–175 lpi 对应约 300–350 PPI。
]

=== 6.3 怎么判断和计算
+ 把成品尺寸换算成英寸：`英寸 = mm ÷ 25.4`。
+ 所需像素 \= `成品尺寸(英寸) × 目标 PPI`。 \
  例：90mm 宽的图按 300 PPI 印刷 →
  `90 ÷ 25.4 × 300 ≈ 1063 像素`，原图宽度至少要有 1063px。
+ 反过来验算有效分辨率：`原图像素 ÷ (成品尺寸mm ÷ 25.4)`。低于 300 PPI
  就说明被放大了，需要换更大的原图或缩小排版尺寸。
+ Typst 里把图片设成 `width: 100%`（撑满版心约 100mm
  以上）之前，先算一下原图像素够不够；`typst compile --ppi` 只影响导出
  PNG 预览的分辨率，#strong[不会]提高 PDF 里位图本身的清晰度。
+ 别用图像软件的"插值放大到
  300dpi"冒充高分辨率；需要放大的图请重新获取高清原图或重绘。

#figure(
  box(width: 160mm, height: 76mm, {
    dlabel(10mm, 5mm, [① 放小：宽 30 mm], weight: "bold", size: 7.5pt, fill: cmyk(0%, 0%, 0%, 84%))
    dlabel(10mm, 9.6mm, [600 px ÷ 1.18 in ≈ 508 PPI], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 67%))
    pixel-grid(10mm, 16mm, 30mm, 20mm, 12, 8)
    dlabel(10mm, 39mm, [像素密 → 清晰], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 73%))

    dlabel(64mm, 5mm, [② 放大到宽 60 mm], weight: "bold", size: 7.5pt, fill: cmyk(0%, 0%, 0%, 84%))
    dlabel(64mm, 9.6mm, [600 px ÷ 2.36 in ≈ 254 PPI（< 300）], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 67%))
    pixel-grid(64mm, 16mm, 60mm, 40mm, 12, 8)
    dlabel(64mm, 59mm, [同样的像素被拉大 → 发虚 / 锯齿], size: 6.8pt, fill: cmyk(0%, 0%, 0%, 73%))

    diag-arrow((44mm, 26mm), (58mm, 26mm), paint: cmyk(0%, 0%, 0%, 65%))
    dlabel(44mm, 31mm, [同一张图], size: 6.5pt, fill: cmyk(0%, 0%, 0%, 67%))

    dlabel(10mm, 68mm, [有效 PPI = 原图像素 ÷ 成品尺寸（英寸）　|　所需像素 = 成品尺寸（英寸）× 目标 PPI], size: 7pt, fill: cmyk(0%, 0%, 0%, 75%))
  }),
  caption: [同一张 600 px 宽的图片：放得越大，有效 PPI 越低、越容易发虚],
  gap: 5pt,
)

=== 6.4 其他图片注意事项
- #strong[矢量优先]：能用 SVG（Typst 支持 SVG 矢量图）就不要用 PNG
  截图；图里的文字最好转为路径或确保字体可用。
- #strong[颜色]：图片先在图像软件中按印厂 ICC 转 CMYK
  再导入，或在印前统一转换；避免带透明通道/滤镜/投影的图，透明与混合在印刷拼合后容易出问题。
- #strong[满版/出血图]：在页面边缘的图要延伸到出血（3mm）；`#place(top + left, ...)`
  或 `page(fill: ...)` 可做满版底色（颜色仍须用 `cmyk()`）。
- #strong[避免]：大面积复杂渐变、阴影、模糊、半透明叠层、屏幕专用的发光效果；若版式必须有，交付前拼合并打样确认。

== 7. 导出与印前检查
=== 7.1 常用命令
```bash
# 生成含出血 PDF（字体从项目目录加载）
typst compile --font-path fonts/ main.typ book.pdf

# 需要 PDF/A 等标准（注意：不支持 PDF/X）
typst compile main.typ --pdf-standard a-2b book.pdf

# 仅导出部分页（按物理页序号）
typst compile main.typ --pages 1-8 book.pdf
```

- 0.15.1 的 `--pdf-standard` 可选：PDF
  1.4/1.5/1.6/1.7/2.0、PDF/A-1b/1a/2b/2u/2a/3b/3u/3a/4/4f/4e、PDF/UA-1（可逗号分隔组合）。#strong[没有
  PDF/X-1a、PDF/X-4]；印厂要求 PDF/X 时用 Acrobat Pro
  Preflight、Ghostscript 或印厂工具转换并做预检。
- `--pages`
  按物理页码（不是页面计数器显示值）导出；`--creation-timestamp`
  可固定创建时间便于可复现构建。
- 先 `typst compile`
  看是否有警告（字体缺失、未知字体族、布局不收敛等），再进入印前。

=== 7.2 印前自检清单
- ☐ 所有颜色：PDF 预检里无 RGB/ICCBased 混入；正文黑为 K100；大面积深色
  TAC 达标；专色/工艺已另标。
- ☐ 字体：全部子集/完整嵌入；无未嵌入字体；无缺字；有商业印刷授权。
- ☐ 页面：成品尺寸正确；出血 3mm；TrimBox
  正确；无无关白边/页面尺寸错误；跨页展开尺寸核对（封面）。
- ☐ 图片：成品尺寸下有效分辨率达标（照片 300–350 PPI、位图线稿 ≥ 1200
  PPI 等，见 6.2）；已转 CMYK 或经印前确认；无透明/低清/拉伸变形。
- ☐
  结构：目录、页码、页眉、交叉引用与正文一致；无孤行孤字/明显排版错误；页数符合装订（骑马订整倍页、胶装最小页数与
  4 的倍数等）。
- ☐
  印前处理：裁切线/角线、拼版、书脊（封面单独排版，按页数与纸张算书脊宽度）、PDF/X
  转换、数码打样/蓝纸确认颜色与套准。

#blockquote[
屏幕/PNG 预览只是排版预览（`typst compile` 导出 PNG
也不做印刷色彩管理），不能当色样；印刷颜色以打样为准。
]

== 8. 可直接用的中文书基本模板（实测可编译）
```typ
// main.typ —— 中文印刷书基本版式骨架
#set page(
  width: 140mm, height: 203mm,                 // 大32开成品尺寸（按印厂改）
  margin: (inside: 22mm, outside: 16mm, top: 20mm, bottom: 18mm),
  bleed: 3mm,                                  // 出血 3mm
  numbering: "1",
  number-align: center,
  header: context {
    if counter(page).get().first() > 1 [
      #set text(size: 9pt, fill: cmyk(0%, 0%, 0%, 60%))
      书名 #h(1fr) 章标题
    ]
  },
)

#set text(
  font: "Noto Serif SC",                       // 换成有授权的字体，族名先 typst fonts 确认
  size: 10.5pt,                                // 五号
  lang: "zh",
  fill: cmyk(0%, 0%, 0%, 100%),                // 正文单色黑
  cjk-latin-spacing: auto,
)
#set par(
  justify: true,
  leading: 0.8em,
  first-line-indent: (amount: 2em, all: true), // 每段首行缩进两字
)

#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  block(above: 1em, below: 1.2em,
    text(font: "Noto Sans SC", size: 16pt,
      fill: cmyk(0%, 0%, 0%, 100%), it))
}

= 第一章 测试章节

这里是正文段落，首行缩进两字符、两端对齐，中英文混排 Typst 测试。

== 小节

#outline(title: [目录], indent: auto, depth: 2)
```

== 9. 常见误区
#align(center)[#table(
  columns: 2,
  align: (col, row) => (auto,auto,).at(col),
  inset: 6pt,
  table.header([误区], [实际情况]),
  [用 `rgb("#000000")` 或默认黑当正文色],
  [实测默认黑/`rgb()` 在 PDF 里是 ICCBased sRGB；必须显式
  `cmyk()`，正文用 K100],
  [把 `cmyk(0, 0, 0, 1)` 当合法参数],
  [报 `expected ratio`，要写 `0%` 或 `0.0`/`1.0`],
  [大面积黑底直接用 `cmyk(0%,0%,0%,100%)`],
  [印出来发灰不实；大色块用复黑并控制总墨量，小字仍用 K100],
  [字体名写 `Noto Serif CJK SC`],
  [实测本机报 `unknown font family` 并回退；以 `typst fonts` 为准],
  [以为 `page(bleed: 3mm)` 会自带裁切线],
  [实测只扩大 MediaBox 并写 TrimBox，无裁切线/无 BleedBox，需印前补],
  [以为 Typst 能直接输出 PDF/X],
  [`--pdf-standard` 无 PDF/X，只有 PDF/A、PDF/UA 等，需外部转换],
  [用 PNG/屏幕截图校色],
  [PNG 预览不做印刷色彩管理，颜色以打样为准],
  [图片直接丢 RGB 截图/网页图],
  [分辨率常不足且不是 CMYK，需重采样/转 CMYK/打样],
  [用图像软件"插值放大到 300 DPI"就放心],
  [只增加像素不增加细节；要按"原图像素 ÷ 成品英寸尺寸"验算有效 PPI（见
  6.3）],
  [导出 PNG 时调大 `--ppi` 当高清源],
  [`--ppi` 只影响 PNG 预览导出，不改变 PDF 中位图的真实分辨率],
  [中文竖排/复杂标点挤压直接上],
  [Typst 无完整竖排支持，复杂标点挤压也有限，需评估与打样],
  [只排正文不管装订],
  [订口边距、页数倍数、书脊宽度、封面展开尺寸都要按印厂工艺核对],
)
]

== 10. 快查
```typ
// 颜色：全部 cmyk
#let ink = cmyk(0%, 0%, 0%, 100%)
#let gray = cmyk(0%, 0%, 0%, 50%)
#set text(fill: ink)

// 页面：成品 + 出血 + 镜像装订边
#set page(width: 140mm, height: 203mm, bleed: 3mm,
  margin: (inside: 22mm, outside: 16mm, top: 20mm, bottom: 18mm))

// 中文正文
#set text(font: "Noto Serif SC", size: 10.5pt, lang: "zh",
  fill: ink, cjk-latin-spacing: auto)
#set par(justify: true, leading: 0.8em,
  first-line-indent: (amount: 2em, all: true))

// 页码与页眉
#set page(numbering: "1", number-align: center,
  header: context { if counter(page).get().first() > 1 [页眉] })
#counter(page).update(1)        // 正文重新从 1 开始
#outline(title: [目录], indent: auto, depth: 2)
```

```bash
typst fonts                                     # 查精确字体族名
typst compile --font-path fonts/ main.typ book.pdf
typst compile --pdf-standard a-2b main.typ book.pdf   # 仅 PDF/A 等；不支持 PDF/X
```

== 11. 关键概念解释（初学者术语表）
=== 11.1 颜色
- #strong[RGB]：红（Red）、绿（Green）、蓝（Blue）三原色#strong[加色]模型，屏幕/手机靠这三束光混合显示颜色，数值越大越亮（如
  `(255, 0, 0)` 是亮红）。
- #strong[十六进制色值（HEX）]：网页和设计软件里表示 RGB 色的简写，形如
  `#1b6ac9`（`#RRGGBB`）。它本质仍是 RGB，不是印刷色。
- #strong[CMYK]：青（Cyan）、品红（Magenta）、黄（Yellow）、黑（Key/Black）四色#strong[减色]模型，印刷机油墨叠印在白纸上，数值表示油墨浓度（0%–100%）。印刷要求用
  CMYK 指定颜色。
- #strong[单色黑（K100）]：只使用黑版 100% 的黑色，即
  `cmyk(0%, 0%, 0%, 100%)`。套印只涉及一块版，边缘干净，适合正文小字、细线。
- #strong[复黑（rich black）]：黑版之外再加入一些 C/M/Y 的黑色（如 C60
  M40 Y40
  K100），印出来更浓更实，适合大面积深色底色；缺点是总墨量高，要按印厂要求控制。
- #strong[总墨量（TAC, Total Area Coverage）]：同一处 C+M+Y+K
  四个百分比之和，如 C60 M40 Y40 K100 的 TAC 是
  240%。总墨量过高油墨不易干、会粘脏，常见上限约
  300%–340%，随纸张/工艺不同，具体问印厂。
- #strong[专色（Spot
  Color）]：不用四色叠印、而用预先调配好的特殊油墨（如 Pantone
  色、烫金、UV 光油等工艺色）单独印一版。Typst
  不直接生成专色版，需印前软件处理。
- #strong[色域 / 色彩空间]：某套颜色系统能表示的颜色范围。RGB 色域通常比
  CMYK 大，所以屏幕上的荧光色、极鲜艳色可能印不出来。
- #strong[DeviceCMYK / ICCBased]：PDF 里记录颜色的两种方式。DeviceCMYK
  直接写四色油墨比例（Typst 的 `cmyk()` 就是这种）；ICCBased 表示按某个
  ICC 配置文件描述的颜色（Typst 的 `rgb()`/默认黑是 ICCBased sRGB）。
- #strong[ICC 配置文件 /
  色彩管理]：描述某个设备（显示器、打印机、印刷机）如何显示颜色的数据文件；印前用
  ICC 把 RGB 图片转换到目标印刷条件（如铜版纸 CMYK），即"按 ICC 转
  CMYK"。
- #strong[输出意图（Output Intent）]：PDF
  里声明"本文件按哪个印刷标准/ICC 条件制作"的信息；Typst
  不写这项信息，这也是它不能直接当 PDF/X 交付的原因之一。

=== 11.2 分辨率与图像
- #strong[像素（px）]：位图图像的最小色块单位。
- #strong[位图（点阵图）]：由像素网格组成的图（JPG、PNG
  等），放大到一定程度会看到马赛克/模糊。
- #strong[矢量图]：用数学路径描述图形（SVG
  等），放大任意倍都清晰；文字、Logo、线条图优先用矢量。
- #strong[PPI（pixels per
  inch）]：每英寸长度里容纳的图像像素数，衡量图像"本身有多密"；印刷按成品尺寸下的有效
  PPI 衡量。
- #strong[DPI（dots per
  inch）]：每英寸长度里设备能打出的点数，描述印刷机/扫描仪等硬件精度；口语里常把图像
  PPI 也叫 DPI。
- #strong[有效分辨率]：图片放到最终排版尺寸后的实际清晰度 \=
  `原图像素 ÷ 成品英寸尺寸`。同一张图放得越大，有效分辨率越低。
- #strong[插值放大]：软件在两个像素之间"猜"出新像素来放大图片（也叫重采样）；只能让图变大，不会凭空增加真实细节。
- #strong[加网线数（LPI, lines per
  inch）]：印刷把连续调图像转成网点时的网线精度（常见 150–175
  lpi）；图像 PPI 通常取 LPI 的 2 倍左右（300–350 PPI）。
- #strong[透明通道（Alpha）]：PNG
  等图片记录"半透明"的通道；印刷没有"透明"，需要印前拼合或改为不透明色。
- #strong[拼合（Flatten）]：把透明、阴影、混合效果合并成普通不透明图形的过程；印前常做，避免印刷/输出时出现色差或显示错误。

=== 11.3 页面、开本与装订
- #strong[开本]：一张全张纸切成多少页的规格（32 开、16
  开等），决定书的大致尺寸。
- #strong[成品尺寸]：裁切完成后的书页实际大小（如大 32 开
  140×203mm）；排版 `page(width, height)` 填的就是它。
- #strong[版心 / 天头 /
  地脚]：版心是正文区域；版心上方空白叫天头、下方空白叫地脚（还有订口、切口两侧留白）。
- #strong[出血（bleed）]：让靠近页边的图/底色越过成品边缘、向外多排一圈（常见
  3mm），防止裁切偏差露白边。
- #strong[裁切线 /
  角线]：印在成品范围外的短线标记，告诉印厂和裁纸机从哪里裁；Typst
  不自动生成。
- #strong[MediaBox / TrimBox / BleedBox]：PDF 页面盒子的名字。MediaBox
  是整张页面（含出血）；TrimBox 是成品裁切范围；BleedBox
  是出血范围（Typst 只写 MediaBox 和 TrimBox）。
- #strong[订口（inside）/
  切口（outside）]：摊开书时靠装订线的一侧是订口，翻页外侧是切口；中文书奇偶页的订口左右相反，所以用
  `inside`/`outside` 让边距自动镜像。
- #strong[书脊]：书合上后书页叠起来的厚度边（封面上印书名/作者的地方）；封面排版时按页数与纸张计算宽度。
- #strong[拼版（Imposition）]：印前把一页页小页面按折页顺序拼到大印刷版上，印完折叠裁切就成书页的过程。
- #strong[装订方式]：骑马订（薄册、铁丝订、页数取 4
  的倍数、摊平差）；胶装（厚书、书脊涂胶、需留订口、通常按 4
  的倍数页）；锁线胶装（线装+胶，更牢、可摊平）；具体页数要求问印厂。
- #strong[页眉 / 页脚 /
  书眉]：页面上方/下方重复出现的书名、章名、页码等信息。

=== 11.4 字体与中文排版
- #strong[pt（磅）]：字号单位，`1pt = 1/72 英寸 ≈ 0.353mm`。常用：五号
  \= 10.5pt、小四 \= 12pt、四号 \= 14pt。
- #strong[em]：相对当前字号的长度单位，`1em`
  等于当前字号大小；`first-line-indent: 2em` 就是缩进两个中文字宽。
- #strong[字体嵌入（embed）]：把字形数据写进
  PDF，保证对方打开不变形/不缺字。
- #strong[子集（subset）]：只嵌入实际用到的那些字形，减小文件体积；Typst
  默认子集嵌入。
- #strong[转曲（convert to
  outlines）]：把文字转成矢量路径，不依赖字体；有些印厂偏好或要求转曲
  PDF。
- #strong[字族名（Family Name）]：字体在系统/软件里的正式名称（如
  `Noto Serif SC`、`SimHei`），必须以 `typst fonts` 输出为准。
- #strong[回退（Fallback）]：指定字体缺字或不存在时自动改用其他字体，可能造成字形/风格不统一。
- #strong[缺字（.notdef）]：字体里找不到某个字符时显示的空白或方块占位符；生僻字、繁体字、异体字要重点检查。
- #strong[避头尾（禁则处理）]：中文排版的断行规则，句号、逗号、右引号等不能放行首，左引号、左括号等不能放行尾；Typst
  配合 `lang: "zh"` 有基础处理。
- #strong[标点挤压]：调整标点符号占位宽度让版面更紧凑、对齐更整齐；Typst
  对复杂标点挤压支持有限，需人工/打样确认。
- #strong[竖排（直排）]：汉字自上而下、从右到左排的版式；Typst
  目前没有完整竖排支持。
- #strong[两端对齐 / 首行缩进 /
  行距]：正文每行左右对齐；每段第一行缩进（中文习惯两字）；行与行之间的空隙（Typst
  用 `leading`）。
- #strong[孤行 /
  寡行]：段落只剩一行被挤到上一页或下一页；中文书追求版面美观时常需人工微调。

=== 11.5 印前与标准
- #strong[印前（Prepress）]：印刷前的准备工作，包括拼版、分色、加网、预检、加裁切线、PDF/X
  转换、制版等。
- #strong[预检（Preflight）]：用软件检查 PDF
  是否符合印刷要求：颜色空间、字体嵌入、分辨率、出血、页数、透明等。Acrobat
  Pro 的 Preflight、Ghostscript、印厂 RIP 都能做。
- #strong[打样（Proof）/
  蓝纸]：正式印刷前先小批量试印（数码样）或做版面检查样（蓝纸），确认颜色、版式与文字后再开印；#strong[屏幕和
  PNG 预览不能替代打样]。
- #strong[PDF/X]：面向印刷交付的 ISO 标准族（如
  PDF/X-1a、PDF/X-4），要求字体嵌入、颜色空间符合 CMYK 或指定
  ICC、页面盒正确、无透明问题（X-1a）等；Typst 不直接输出
  PDF/X，需要印前软件转换。
- #strong[PDF/A]：面向长期归档的 ISO PDF 标准（Typst 可通过
  `--pdf-standard a-2b` 等输出）。
- #strong[PDF/UA]：面向无障碍阅读（辅助技术可读）的 PDF 标准，Typst 支持
  `--pdf-standard ua-1`。
- #strong[PDF 1.4–2.0]：PDF
  的版本号，影响支持的特性（透明度、压缩等）；普通印刷交付常用 PDF
  1.4–1.7，按印厂要求选。
