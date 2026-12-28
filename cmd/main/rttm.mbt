///|
/// 用微秒表示秒数，拒绝精度损失、负数和超过库上限的时间。
fn micros(value : String) -> Int64? {
  let mut digits = 0
  let mut dot = false
  let mut precision = 0
  let mut units = 0L
  for ch in value {
    if ch == '.' && !dot && digits > 0 {
      dot = true
      continue
    }
    if !ch.is_ascii_digit() {
      return None
    }
    if dot {
      if precision == 6 {
        return None
      }
      precision += 1
    }
    digits += 1
    units = units * 10L + (ch.to_int() - 48).to_int64()
    if units > 1000000000000L {
      return None
    }
  }
  if digits == 0 || (dot && precision == 0) {
    return None
  }
  for _ in precision..<6 {
    units *= 10L
    if units > 1000000000000L {
      return None
    }
  }
  Some(units)
}

///|
priv struct Channel {
  reference : Array[@turnscore.Turn]
  hypothesis : Array[@turnscore.Turn]
  windows : Array[@turnscore.Span]
}

///|
/// RTTM 和 UEM 都按空白分隔。空行与以分号开头的注释不属于数据行。
fn fields(line : StringView) -> Array[String] {
  let clean = line.trim()
  if clean.is_empty() || clean.has_prefix(";") {
    return []
  }
  clean
  .to_owned()
  .replace_all(old="\t", new=" ")
  .split(" ")
  .filter(s => !s.is_empty())
  .map(s => s.to_owned())
  .to_array()
}

///|
fn score_files(
  refdata : String,
  sysdata : String,
  uem : String,
) -> Result[Json, String] {
  let channels : Map[(String, String), Channel] = Map([])
  // 依首次出现的 UEM 文件和声道顺序输出，便于逐条回查。
  let keys = []
  let mut line = 0
  for raw in uem.split("\n") {
    line += 1
    let w = fields(raw)
    if w.is_empty() {
      continue
    }
    guard w.length() == 4 &&
      micros(w[2]) is Some(a) &&
      micros(w[3]) is Some(b) &&
      a < b else {
      return Err(
        "UEM 第 \{line} 行需四列，开始秒必须早于结束秒，小数最多六位，注释须独占一行",
      )
    }
    let key = (w[0], w[1])
    if channels.get(key) is None {
      keys.push(key)
    }
    let group = channels.get_or_init(key, () => {
      reference: [],
      hypothesis: [],
      windows: [],
    })
    group.windows.push({ start: a, stop: b, })
  }
  if channels.is_empty() {
    return Err("UEM 没有有效的评估窗口")
  }
  for side, text in [refdata, sysdata] {
    let name = if side == 0 { "参考" } else { "系统" }
    line = 0
    for raw in text.split("\n") {
      line += 1
      let w = fields(raw)
      if w.is_empty() {
        continue
      }
      guard w.length() == 10 && w[0] == "SPEAKER" && w[7] != "<NA>" else {
        return Err(
          "\{name} RTTM 第 \{line} 行需要十列 SPEAKER 标注和有效的说话人标签，注释须独占一行",
        )
      }
      guard channels.get((w[1], w[2])) is Some(group) else {
        return Err(
          "\{name} RTTM 第 \{line} 行的文件或声道未在 UEM 中声明",
        )
      }
      guard micros(w[3]) is Some(a) &&
        micros(w[4]) is Some(dt) &&
        dt > 0L &&
        a + dt <= 1000000000000L else {
        return Err(
          "\{name} RTTM 第 \{line} 行的开始秒或持续秒数无效，持续时间须为正，小数最多六位，结束不超过 1000000 秒",
        )
      }
      let turns = if side == 0 { group.reference } else { group.hypothesis }
      turns.push({ speaker: w[7], start: a, stop: a + dt, })
    }
  }
  let totals = []
  let reports : Array[Json] = []
  for key in keys {
    let group = channels[key]
    let result = match
      @turnscore.score(group.reference, group.hypothesis, group.windows) {
      Ok(r) => r
      Err(TooManySpeakers) =>
        return Err("\{key.0} 声道 \{key.1} 的单侧说话人超过 256 名")
      Err(_) => return Err("\{key.0} 声道 \{key.1} 的标注无法计分")
    }
    totals.push(result.totals)
    reports.push({
      "file": Json(key.0),
      "channel": Json(key.1),
      "result": report_json(result, result.review()),
    })
  }
  guard @turnscore.pool(totals) is Ok(total) else {
    return Err("汇总人时长超过 64 位整数范围")
  }
  Ok({
    "unit": "us",
    "recordings": Json(reports),
    "pooled": Json(totals_json(total)),
  })
}
