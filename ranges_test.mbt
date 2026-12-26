///|
test "容忍边界以单侧长度计，先并相邻段" {
  let turns : Array[@turnscore.Turn] = [
    { speaker: "A", start: 5L, stop: 8L, },
    { speaker: "A", start: 8L, stop: 11L, },
  ]
  let spans : Array[@turnscore.Span] = [
    { start: 2L, stop: 14L, },
    { start: 0L, stop: 5L, },
  ]
  let result = @turnscore.evaluation_windows(turns, spans, collar=2L).unwrap()
  assert_true(
    result ==
    [
      { start: 0L, stop: 3L, },
      { start: 7L, stop: 9L, },
      { start: 13L, stop: 14L, },
    ],
  )
  assert_true(
    @turnscore.evaluation_windows(turns, spans, collar=10L).unwrap() == [],
  )
  assert_true(
    @turnscore.evaluation_windows(turns, spans, collar=-1L) is Err(BadCollar),
  )
}

///|
test "遮罩跨越多个计分区间" {
  let w = @turnscore.evaluation_windows(
    [{ speaker: "A", start: 10L, stop: 30L, }],
    [
      { start: 4L, stop: 6L, },
      { start: 9L, stop: 11L, },
      { start: 14L, stop: 20L, },
    ],
    collar=5L,
  ).unwrap()
  assert_true(w == [{ start: 4L, stop: 5L, }, { start: 15L, stop: 20L, }])
}
