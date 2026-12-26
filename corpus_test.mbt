///|
test "汇总按人时长加权，静音录音仍可增加总误差" {
  let x : @turnscore.Totals = {
    reference: 100L,
    missed: 10L,
    false_alarm: 0L,
    confusion: 0L,
  }
  let y : @turnscore.Totals = {
    reference: 0L,
    missed: 0L,
    false_alarm: 150L,
    confusion: 0L,
  }
  assert_true(@turnscore.pool([x, y]).unwrap().der() == Some(1.6))
  assert_true(@turnscore.pool([]).unwrap().der() == None)
}

///|
test "汇总溢出和不可能的计数" {
  let t : @turnscore.Totals = {
    reference: 0L,
    missed: 0L,
    false_alarm: 9223372036854775807L,
    confusion: 0L,
  }
  assert_true(@turnscore.pool([t, t]) is Err(BadTotals(1)))
  assert_true(
    @turnscore.pool([
      { reference: 1L, missed: 1L, false_alarm: 0L, confusion: 1L, },
    ])
    is Err(BadTotals(0)),
  )
}
