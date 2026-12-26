///|
/// 统一使用半开区间。相邻及重叠区间会先取并集。
#derive(Eq)
pub(all) struct Span {
  start : Int64
  stop : Int64
}

///|
fn unite(ranges : Array[Span]) -> Array[Span] {
  let sorted = ranges.copy()
  sorted.sort_by((a, b) => a.start.compare(b.start))
  let out : Array[Span] = []
  for r in sorted {
    let k = out.length() - 1
    if k < 0 || out[k].stop < r.start {
      out.push(r)
    } else if out[k].stop < r.stop {
      out[k] = { start: out[k].start, stop: r.stop, }
    }
  }
  out
}

///|
/// 从指定评估范围减去参考边界两侧各 collar 个时间刻度。相接的同人段先合并。
pub fn evaluation_windows(
  reference : Array[Turn],
  areas : Array[Span],
  collar~ : Int64 = 0L,
) -> Result[Array[Span], Issue] {
  if collar < 0L || collar > 1000000000000L {
    return Err(BadCollar)
  }
  for i, r in areas {
    if !valid(r.start, r.stop) {
      return Err(BadSpan(i))
    }
  }
  let refset = match normalize(reference) {
    Err(e) => return Err(e)
    Ok(v) => v
  }
  if collar == 0L {
    return Ok(unite(areas))
  }
  let masks : Array[Span] = []
  for t in refset {
    for at in [t.start, t.stop] {
      masks.push({ start: at - collar, stop: at + collar, })
    }
  }
  let blocked = unite(masks)
  let out = []
  let mut j = 0
  for a in unite(areas) {
    let mut cursor = a.start
    while j < blocked.length() && blocked[j].start < a.stop {
      let m = blocked[j]
      if cursor < m.start {
        out.push({ start: cursor, stop: m.start, })
      }
      if m.stop > cursor {
        cursor = m.stop
      }
      if cursor >= a.stop {
        break
      }
      j += 1
    }
    if cursor < a.stop {
      out.push({ start: cursor, stop: a.stop, })
    }
  }
  Ok(out)
}
