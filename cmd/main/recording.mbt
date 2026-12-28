///|
/// 一次对齐一段录音，标签只在该录音内有意义。所有时间使用同一刻度。
#derive(FromJson)
priv struct Recording {
  reference : Array[(String, Int64, Int64)]
  hypothesis : Array[(String, Int64, Int64)]
  windows : Array[(Int64, Int64)]
  collar : Int64?
  skip_overlap : Bool?
  gap : Int64?
}

///|
fn turns(rows : Array[(String, Int64, Int64)]) -> Array[@turnscore.Turn] {
  rows.map(row => { speaker: row.0, start: row.1, stop: row.2, })
}

///|
fn score_recording(text : String) -> Result[Json, String] {
  let input = @json.parse(text, reject_duplicate_keys=true) catch {
    _ => return Err("JSON 格式错误或键名重复")
  }
  guard input is Object(fields) else {
    return Err("需要一个录音标注对象")
  }
  for key, v in fields {
    match key {
      "reference"
      | "hypothesis"
      | "windows"
      | "collar"
      | "skip_overlap"
      | "gap" => ()
      _ => return Err("未知的标注字段 \{key}")
    }
    if v is Null {
      return Err("字段 \{key} 不能为 null")
    }
  }
  let clip : Recording = @json.from_json(input) catch {
    _ =>
      return Err(
        "请检查 reference、hypothesis、windows 和可选字段，时间须为整数字符串",
      )
  }
  let gap = clip.gap.unwrap_or(0L)
  if gap < 0L {
    return Err("合并间隔 gap 不能为负")
  }
  let reference = turns(clip.reference)
  let hypothesis = turns(clip.hypothesis)
  let windows : Array[@turnscore.Span] = clip.windows.map(w => {
    start: w.0,
    stop: w.1,
  })
  let report = match
    @turnscore.score(
      reference,
      hypothesis,
      windows,
      collar=clip.collar.unwrap_or(0L),
      skip_overlap=clip.skip_overlap.unwrap_or(false),
    ) {
    Ok(r) => r
    Err(InvalidTurn(i)) => {
      let side = if @turnscore.normalize(reference) is Err(_) {
        "reference"
      } else {
        "hypothesis"
      }
      return Err("\{side} 的第 \{i} 号发言区间或标签无效")
    }
    Err(BadSpan(i)) => return Err("第 \{i} 号评估窗口无效")
    Err(BadCollar) => return Err("单侧容差 collar 越界")
    Err(TooManySpeakers) => return Err("单侧说话人超过 256 名")
    Err(BadMatrix | BadTotals(_)) =>
      return Err("无法计算标签映射或汇总时长")
  }
  Ok(report_json(report, gap))
}

///|
fn report_json(report : @turnscore.Report, gap : Int64) -> Json {
  let review : Array[Json] = []
  for item in report.review(gap~) {
    review.push({
      "start": Json(item.span.start),
      "stop": Json(item.span.stop),
      "error_time": Json(item.total),
      "segments": Json(item.count),
    })
  }
  let stats = totals_json(report.totals)
  stats["mapping"] = Json(report.mapping)
  stats["review"] = Json(review)
  Json(stats)
}

///|
fn totals_json(t : @turnscore.Totals) -> Map[String, Json] {
  // 对外约定 der 是数值或 null，静音样本不参与除法。
  let ratio = match t.der() {
    Some(d) => Json(d)
    None => @json.null
  }
  {
    "reference": Json(t.reference),
    "missed": Json(t.missed),
    "false_alarm": Json(t.false_alarm),
    "confusion": Json(t.confusion),
    "der": ratio,
  }
}
