///|
/// Node 同时传入解释器和脚本名，其他目标只传入程序名。
#cfg(target="js")
const ArgStart : Int32 = 2

///|
#cfg(not(target="js"))
const ArgStart : Int32 = 1

///|
fn main {
  let args = @env.args()
  if args.length() <= ArgStart {
    return demo()
  }
  let answer = if args[ArgStart] == "--rttm" {
    if args.length() == ArgStart + 4 {
      score_files(args[ArgStart + 1], args[ArgStart + 2], args[ArgStart + 3])
    } else {
      Err(
        "请在 --rttm 后依次传入参考标注、系统标注和 UEM 评估范围的文本",
      )
    }
  } else if args.length() == ArgStart + 1 {
    score_recording(args[ArgStart])
  } else {
    Err("请传入一个 JSON 对象，用单引号包住整个参数")
  }
  match answer {
    Ok(out) => println(out.stringify())
    Err(message) => {
      println(({ "error": Json(message) } : Json).stringify())
      @env.exit(2)
    }
  }
}

///|
/// 同一场会议有短暂插话、一次换人延迟和最后的误报。
fn demo() -> Unit {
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
