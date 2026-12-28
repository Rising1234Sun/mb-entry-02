///|
/// 覆核清单。total 按人时长计，start/stop 是包含错误片段的实际录音范围。
#derive(Eq)
pub(all) struct Review {
  span : Span
  total : Int64
  count : Int32
}

///|
/// 校验外部传入的合并间隔。负数返回 None，合法的空清单返回 Some([])。
pub fn Report::review_checked(self : Report, gap~ : Int64) -> Array[Review]? {
  if gap < 0L {
    None
  } else {
    Some(self.review(gap~))
  }
}

///|
/// 将相邻的异常按给定间隔合并，再按误差总时长倒序排列；合并时不把正确的间隔计入错误。
/// 保留旧版负间隔表示逐段列出的语义。校验用户输入时用 review_checked。
pub fn Report::review(self : Report, gap~ : Int64 = 0L) -> Array[Review] {
  let out : Array[Review] = []
  for fault in self.faults {
    let span = fault.span
    let total = (span.stop - span.start) *
      (fault.confusion + fault.false_alarm + fault.missed).to_int64()
    let k = out.length() - 1
    if gap >= 0L && k >= 0 && span.start - out[k].span.stop <= gap {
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
