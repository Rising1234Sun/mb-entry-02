///|
/// 逐录音完成身份映射后再合并时长，保留纯静音录音的误报。
/// 为保证 64 位整数可表示，合并前对各字段及总错误时长逐项检查。
pub fn pool(items : Array[Totals]) -> Result[Totals, Issue] {
  let mut reference = 0L
  let mut used = 0L
  let mut missed = 0L
  let mut false_alarm = 0L
  let mut confusion = 0L
  let bound = 9223372036854775807L
  for i, r in items {
    if r.reference < 0L ||
      r.missed < 0L ||
      r.confusion < 0L ||
      r.false_alarm < 0L ||
      r.missed > r.reference ||
      r.confusion > r.reference - r.missed ||
      r.reference > bound - reference {
      return Err(BadTotals(i))
    }
    for k in [r.missed, r.false_alarm, r.confusion] {
      if k > bound - used {
        return Err(BadTotals(i))
      }
      used += k
    }
    reference += r.reference
    missed += r.missed
    false_alarm += r.false_alarm
    confusion += r.confusion
  }
  Ok({ reference, missed, false_alarm, confusion, })
}
