///|
/// 同一场会议有短暂插话、一次换人延迟和最后的误报。
fn main {
  let truth : Array[@turnscore.Turn] = [
    { speaker: "甲", start: 0L, stop: 6000L, },
    { speaker: "乙", start: 4000L, stop: 9000L, },
  ]
  let result : Array[@turnscore.Turn] = [
    { speaker: "S2", start: 0L, stop: 7000L, },
    { speaker: "S1", start: 7000L, stop: 10000L, },
  ]
  let coverage : Array[@turnscore.Span] = [{ start: 0L, stop: 10000L, }]
  let report = @turnscore.score(truth, result, coverage).unwrap()
  let t = report.totals
  guard t.reference == 11000L &&
    t.missed == 2000L &&
    t.false_alarm == 1000L &&
    t.confusion == 1000L else {
    abort("统计口径检查失败")
  }
  for pair in report.mapping {
    println("\{pair.0} 对应 \{pair.1}")
  }
  println(
    "参考人时长 \{t.reference} 毫秒，漏检 \{t.missed}，误报 \{t.false_alarm}，混淆 \{t.confusion}",
  )
  let percent = (t.der().unwrap() * 10000.0 + 0.5).to_int()
  println("DER \{percent/100}.\{percent%100}%")
  for item in report.review() {
    println(
      "复听 \{item.span.start} 至 \{item.span.stop} 毫秒，误差 \{item.total} 人毫秒",
    )
  }
}
