///|
/// reference 是参考人时长，重叠时同时计入每个参考说话人。
#derive(Eq)
pub(all) struct Totals {
  reference : Int64
  missed : Int64
  false_alarm : Int64
  confusion : Int64
}

///|
/// 返回比例。没有参考语音时不做除法，误报时长仍然有效。
pub fn Totals::der(self : Totals) -> Double? {
  if self.reference == 0L {
    return None
  }
  Some(
    (
      self.missed.to_double() +
      self.false_alarm.to_double() +
      self.confusion.to_double()
    ) /
    self.reference.to_double(),
  )
}

///|
/// 只记录有错误的区间。各错误字段是该段的说话人数，乘上段长得到人时长。
#derive(Eq)
pub(all) struct Fault {
  span : Span
  refs : Array[String]
  hyps : Array[String]
  missed : Int32
  false_alarm : Int32
  confusion : Int32
}

///|
#derive(Eq)
pub(all) struct Report {
  mapping : Array[(String, String)]
  totals : Totals
  faults : Array[Fault]
}

///|
/// 单录音内全局最优匹配。映射按 (参考标签, 待测标签) 返回。
pub fn score(
  reference : Array[Turn],
  hypothesis : Array[Turn],
  regions : Array[Span],
  collar~ : Int64 = 0L,
  skip_overlap~ : Bool = false,
) -> Result[Report, Issue] {
  let t = match timeline(reference, hypothesis, regions, collar) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let w = accumulate(t, skip_overlap)
  let pairs = match best_pairs(w.weights) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let ids = Array::make(t.refs.length(), -1)
  let mapping = []
  for p in pairs {
    ids[p.0] = p.1
    mapping.push((t.refs[p.0], t.hyps[p.1]))
  }
  let faults = []
  let mut target = 0L
  let mut extra = 0L
  let mut missing = 0L
  let mut swapped = 0L
  visit(t, skip_overlap, (span, a, b) => {
    let dt = span.stop - span.start
    let mut correct = 0
    for i in a {
      if b.contains(ids[i]) {
        correct += 1
      }
    }
    let n = a.length()
    let m = b.length()
    let joint = if m < n { m } else { n }
    target += dt * n.to_int64()
    missing += dt * (n - joint).to_int64()
    extra += dt * (m - joint).to_int64()
    swapped += dt * (joint - correct).to_int64()
    if n != correct || m != correct {
      faults.push({
        span,
        refs: a.map(i => t.refs[i]),
        hyps: b.map(i => t.hyps[i]),
        missed: n - joint,
        false_alarm: m - joint,
        confusion: joint - correct,
      })
    }
  })
  let totals = {
    reference: target,
    missed: missing,
    false_alarm: extra,
    confusion: swapped,
  }
  Ok({ totals, mapping, faults, })
}
