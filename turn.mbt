///|
/// 整数时间刻度，建议用毫秒。所有时间段左闭右开。
#derive(Eq)
pub(all) struct Turn {
  speaker : String
  start : Int64
  stop : Int64
}

///|
#derive(Eq)
pub(all) enum Issue {
  InvalidTurn(Int32)
  TooManySpeakers
  BadMatrix
  BadSpan(Int32)
  BadCollar
  BadTotals(Int32)
}

///|
fn valid(start : Int64, stop : Int64) -> Bool {
  start >= 0L && stop > start && stop <= 1000000000000L
}

///|
/// 合并同一说话人的重复、相交和相接段。不同说话人同时发言会被保留。
pub fn normalize(input : Array[Turn]) -> Result[Array[Turn], Issue] {
  let turns = input.copy()
  for i, t in turns {
    if t.speaker.trim().is_empty() || !valid(t.start, t.stop) {
      return Err(InvalidTurn(i))
    }
  }
  turns.sort_by((a, b) => {
    let d = a.speaker.compare(b.speaker)
    if d != 0 {
      d
    } else {
      a.start.compare(b.start)
    }
  })
  let out : Array[Turn] = []
  let mut count = 0
  for t in turns {
    let n = out.length()
    if n == 0 || out[n - 1].speaker != t.speaker {
      count += 1
      if count > 256 {
        return Err(TooManySpeakers)
      }
      out.push(t)
    } else if out[n - 1].stop < t.start {
      out.push(t)
    } else if out[n - 1].stop < t.stop {
      out[n - 1] = {
        speaker: t.speaker,
        start: out[n - 1].start,
        stop: t.stop,
      }
    }
  }
  Ok(out)
}
