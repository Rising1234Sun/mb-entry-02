///|
test "静音误报、重叠漏检、身份混淆分别计时" {
  let a : Array[@turnscore.Turn] = [
    { speaker: "A", start: 0L, stop: 6L, },
    { speaker: "B", start: 4L, stop: 9L, },
  ]
  let b : Array[@turnscore.Turn] = [
    { speaker: "y", start: 0L, stop: 7L, },
    { speaker: "x", start: 7L, stop: 10L, },
  ]
  let r = @turnscore.score(a, b, [{ start: 0L, stop: 10L, }]).unwrap()
  assert_true(r.mapping == [("A", "y"), ("B", "x")])
  assert_true(
    r.totals == { reference: 11L, missed: 2L, false_alarm: 1L, confusion: 1L, },
  )
  assert_true(r.totals.der() == Some(4.0 / 11.0))
  assert_true(r.faults.length() == 3)
  assert_true(r.faults[1].span == { start: 6L, stop: 7L, })
}

///|
test "无参考语音时保留误报" {
  let r = @turnscore.score([], [{ speaker: "y", start: 2L, stop: 9L, }], [
    { start: 0L, stop: 10L, },
  ]).unwrap()
  assert_true(r.totals.der() == None)
  assert_true(r.totals.false_alarm == 7L)
}

///|
test "参考标签任意更名" {
  let a : Array[@turnscore.Turn] = [
    { speaker: "P", start: 2L, stop: 9L, },
    { speaker: "Q", start: 0L, stop: 2L, },
  ]
  let b : Array[@turnscore.Turn] = [
    { speaker: "S", start: 0L, stop: 2L, },
    { speaker: "T", start: 2L, stop: 9L, },
  ]
  assert_true(
    @turnscore.score(a, b, [{ start: 0L, stop: 10L, }]).unwrap().totals.der() ==
    Some(0.0),
  )
}
