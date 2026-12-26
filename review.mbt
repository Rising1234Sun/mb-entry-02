///|
/// 覆核清单。total 按人时长计，start/stop 是包含错误片段的实际录音范围。
#derive(Eq)
pub(all) struct Review {
  span : Span
  total : Int64
  count : Int32
}

///|
/// 将相邻的异常按给定间隔合并，再按误差总时长倒序排列；合并时不把正确的间隔计入错误。
pub fn Report::review(self : Report, gap~ : Int64 = 0L) -> Array[Review] {
  let out : Array[Review] = []
  for fault in self.faults {
    let span = fault.span
    let total = (span.stop - span.start) *
      (fault.confusion + fault.false_alarm + fault.missed).to_int64()
    let k = out.length() - 1
    if k >= 0 && span.start - out[k].span.stop <= gap {
      let prev = out[k]
      out[k] = {
        span: { start: prev.span.start, stop: span.stop, },
        total: prev.total + total,
        count: prev.count + 1,
      }
    } else {
      out.push({ span, total, count: 1, })
    }
  }
  out.sort_by((a, b) => {
    let d = b.total.compare(a.total)
    if d != 0 {
      d
    } else {
      a.span.start.compare(b.span.start)
    }
  })
  out
}
