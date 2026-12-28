///|
test "发言最多的局部配对并不一定给出最小误差" {
  let truth : Array[@turnscore.Turn] = [
    { speaker: "A", start: 0L, stop: 17L, },
    { speaker: "B", start: 17L, stop: 25L, },
  ]
  let heard : Array[@turnscore.Turn] = [
    { speaker: "x", start: 0L, stop: 9L, },
    { speaker: "y", start: 9L, stop: 17L, },
    { speaker: "x", start: 17L, stop: 27L, },
  ]
  let r = @turnscore.score(truth, heard, [
    { start: 0L, stop: 11L, },
    { start: 0L, stop: 25L, },
    { start: 25L, stop: 27L, },
  ]).unwrap()
  assert_true(r.mapping == [("A", "y"), ("B", "x")])
  assert_true(
    r.totals == { reference: 25L, missed: 0L, false_alarm: 2L, confusion: 9L, },
  )
  let groups = r.review(gap=16L)
  assert_true(groups.length() == 1 && groups[0].total == 11L)
}

///|
test "忽略参考重叠后仍要计算系统额外发言" {
  let r = @turnscore.score(
    [
      { speaker: "甲", start: 0L, stop: 9L, },
      { speaker: "乙", start: 5L, stop: 15L, },
    ],
    [
      { speaker: "x", start: 0L, stop: 10L, },
      { speaker: "y", start: 6L, stop: 13L, },
    ],
    [{ start: 0L, stop: 15L, }],
    skip_overlap=true,
  ).unwrap()
  assert_true(
    r.totals == { reference: 11L, missed: 2L, false_alarm: 1L, confusion: 0L, },
  )
  assert_true(r.review()[0].span == { start: 13L, stop: 15L, })
}

///|
test "跨录音同名说话人必须先按文件映射再汇总" {
  let refset : Array[@turnscore.Turn] = [
    { speaker: "A", start: 1L, stop: 11L, },
  ]
  let window : Array[@turnscore.Span] = [{ start: 0L, stop: 12L, }]
  let r = @turnscore.score(
    refset,
    [{ speaker: "x", start: 1L, stop: 11L, }],
    window,
  ).unwrap()
  let q = @turnscore.score(
    refset,
    [{ speaker: "y", start: 1L, stop: 10L, }],
    window,
  ).unwrap()
  let silent = @turnscore.score(
    [],
    [{ speaker: "x", start: 1L, stop: 10L, }],
    window,
  ).unwrap()
  let sum = @turnscore.pool([r.totals, q.totals, silent.totals]).unwrap()
  assert_true(sum.der() == Some(0.5))
}
