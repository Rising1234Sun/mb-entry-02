///|
test "用精确边界求交，不按固定帧舍入" {
  let a : Array[@turnscore.Turn] = [
    { speaker: "A", start: 0L, stop: 6L, },
    { speaker: "B", start: 4L, stop: 9L, },
  ]
  let b : Array[@turnscore.Turn] = [
    { speaker: "x", start: 0L, stop: 7L, },
    { speaker: "y", start: 6L, stop: 10L, },
  ]
  let regions : Array[@turnscore.Span] = [{ start: 1L, stop: 10L, }]
  assert_true(
    @turnscore.overlap(a, b, regions).unwrap().weights == [[5L, 0L], [3L, 3L]],
  )
  assert_true(
    @turnscore.overlap(a, b, regions, skip_overlap=true).unwrap().weights ==
    [[3L, 0L], [1L, 3L]],
  )
  assert_true(
    @turnscore.overlap(a, b, []).unwrap().weights == [[0L, 0L], [0L, 0L]],
  )
}
