///|
test "去重不丢失异人重叠" {
  let a : @turnscore.Turn = { speaker: "甲", start: 0L, stop: 6L, }
  let b : @turnscore.Turn = { speaker: "甲", start: 4L, stop: 9L, }
  let c : @turnscore.Turn = { speaker: "乙", start: 2L, stop: 3L, }
  let times = @turnscore.normalize([b, c, a, c, a]).unwrap()
  assert_true(times.length() == 2)
  assert_true(times.contains({ speaker: "甲", start: 0L, stop: 9L, }))
  assert_true(times.contains(c))
}

///|
test "拒绝无效时间和空白人名" {
  assert_true(
    @turnscore.normalize([{ speaker: "  ", start: 0L, stop: 1L, }])
    is Err(InvalidTurn(0)),
  )
  assert_true(
    @turnscore.normalize([{ speaker: "河", start: 4L, stop: 4L, }])
    is Err(InvalidTurn(0)),
  )
  assert_true(
    @turnscore.normalize([{ speaker: "赵", start: 4L, stop: 1000000000001L, }])
    is Err(InvalidTurn(0)),
  )
}
