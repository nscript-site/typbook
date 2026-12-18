// 给跨页表格打上续表

#let table-continue = state("table-continue", false)

#set page(height: 7cm) // 测试跨页，正式使用删掉这行

#table(
  columns: 4,
  // 表头行，跨页重复
  table.header(
    table.cell(colspan: 4, stroke: none, align(right)[
      #context if table-continue.get() {
        [续表]
      } else {
        table-continue.update(true)
        []
      }
    ]),
    [序号], [名称], [数值], [备注],
  ),

  // 填充多行，用来触发跨页
  ..for i in range(16) {
    ([#i], [项目 #i], [#(i * 10)], [示例内容])
  }
)