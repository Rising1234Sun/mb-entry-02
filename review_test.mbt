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

///|
test "受检入口区分负间隔与空结果，保留旧调用的逐段语义" {
  let empty = @turnscore.score([], [], []).unwrap()
  assert_true(empty.review_checked(gap=0L) == Some([]))
  assert_true(empty.review_checked(gap=-1L) == None)
  let r = @turnscore.score(
    [],
    [
      { speaker: "x", start: 0L, stop: 1L, },
      { speaker: "y", start: 1L, stop: 2L, },
    ],
    [{ start: 0L, stop: 2L, }],
  ).unwrap()
  assert_true(r.review_checked(gap=-1L) == None)
  assert_true(r.review_checked(gap=0L) == Some(r.review()))
  assert_true(r.review().length() == 1 && r.review(gap=-1L).length() == 2)
  assert_true(
    r.review_checked(gap=9223372036854775807L).unwrap()[0].total == 2L,
  )
}
