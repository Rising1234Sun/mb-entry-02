///|
priv struct Edge {
  tick : Int64
  side : Int32
  id : Int32
  on : Bool
}

///|
fn endpoints(
  turns : Array[Turn],
  side : Int32,
  events : Array[Edge],
) -> Array[String] {
  let names : Array[String] = []
  for t in turns {
    if names.last() != Some(t.speaker) {
      names.push(t.speaker)
    }
    let id = names.length() - 1
    events.push({ tick: t.start, side, id, on: true, })
    events.push({ tick: t.stop, side, id, on: false, })
  }
  names
}

///|
priv struct Timeline {
  events : Array[Edge]
  refs : Array[String]
  hyps : Array[String]
}

///|
fn timeline(
  reference : Array[Turn],
  hypothesis : Array[Turn],
  regions : Array[Span],
  collar : Int64,
) -> Result[Timeline, Issue] {
  let left = match normalize(reference) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let right = match normalize(hypothesis) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let kept = match evaluation_windows(left, regions, collar~) {
    Ok(v) => v
    Err(e) => return Err(e)
  }
  let events = []
  let refs = endpoints(left, 0, events)
  let hyps = endpoints(right, 1, events)
  for k in kept {
    events.push({ tick: k.start, side: 2, id: 0, on: true, })
    events.push({ tick: k.stop, side: 2, id: 0, on: false, })
  }
  events.sort_by((a, b) => a.tick.compare(b.tick))
  Ok({ events, refs, hyps, })
}

///|
fn active(bits : Array[Bool]) -> Array[Int32] {
  let out = []
  for i, flag in bits {
    if flag {
      out.push(i)
    }
  }
  out
}

///|
/// 同一时刻的全部边界先生效，只对相邻时刻之间的正时长统计。
fn visit(
  t : Timeline,
  skip_overlap : Bool,
  f : (Span, Array[Int32], Array[Int32]) -> Unit,
) -> Unit {
  let left = Array::make(t.refs.length(), false)
  let right = Array::make(t.hyps.length(), false)
  let mut keep = false
  let mut start = 0L
  for event in t.events {
    if event.tick > start && keep {
      let truth = active(left)
      if !skip_overlap || truth.length() <= 1 {
        f({ start, stop: event.tick, }, truth, active(right))
      }
    }
    match event.side {
      0 => left[event.id] = event.on
      1 => right[event.id] = event.on
      _ => keep = event.on
    }
    start = event.tick
  }
}

///|
/// 行、列标签均按名称排序。矩阵元素为被计分区域内的共现刻度数。
#derive(Eq)
pub(all) struct Overlap {
  reference : Array[String]
  hypothesis : Array[String]
  weights : Array[Array[Int64]]
}

///|
fn accumulate(t : Timeline, skip_overlap : Bool) -> Overlap {
  let weights = Array::makei(t.refs.length(), _ => {
    Array::make(t.hyps.length(), 0L)
  })
  visit(t, skip_overlap, (span, a, b) => {
    for i in a {
      for j in b {
        weights[i][j] = weights[i][j] + (span.stop - span.start)
      }
    }
  })
  { reference: t.refs, hypothesis: t.hyps, weights, }
}

///|
/// skip_overlap 只排除参考标注中多人同时发言的片段。
pub fn overlap(
  reference : Array[Turn],
  hypothesis : Array[Turn],
  regions : Array[Span],
  collar~ : Int64 = 0L,
  skip_overlap~ : Bool = false,
) -> Result[Overlap, Issue] {
  match timeline(reference, hypothesis, regions, collar) {
    Err(e) => Err(e)
    Ok(t) => Ok(accumulate(t, skip_overlap))
  }
}
