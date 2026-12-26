///|
test "错段归并不会把中间正确的时刻算成错误" {
  let b : Array[@turnscore.Turn] = [
    { speaker: "x", start: 0L, stop: 3L, },
    { speaker: "y", start: 4L, stop: 7L, },
    { speaker: "x", start: 11L, stop: 15L, },
    { speaker: "z", start: 11L, stop: 13L, },
  ]
  let r = @turnscore.score([], b, [{ start: 0L, stop: 16L, }]).unwrap()
  assert_true(r.review()[0].total == 6L)
  let groups = r.review(gap=1L)
  assert_true(groups.length() == 2)
  assert_true(
    groups[0] == { span: { start: 0L, stop: 7L, }, total: 6L, count: 2, },
  )
  assert_true(groups[1].total == 6L)
}
