///|
/// 独立按单刻度离散，未复用分段、二分匹配或累计器。三人场景遍历六种指派。
fn brute(
  a : Array[Int32],
  b : Array[Int32],
  radius : Int32,
  skip : Bool,
) -> Totals {
  let mut ref_time = 0L
  let mut missed = 0L
  let mut extra = 0L
  let mut both = 0L
  let mut correct = 0L
  let exclude = Array::make(a.length(), false)
  for i in 0..<(a.length() + 1) {
    let before = if i == 0 { 0 } else { a[i - 1] }
    let after = if i == a.length() { 0 } else { a[i] }
    if before != after {
      for j in 0..<a.length() {
        if j >= i - radius && j < i + radius {
          exclude[j] = true
        }
      }
    }
  }
  for p in [[1, 2, 4], [1, 4, 2], [2, 1, 4], [2, 4, 1], [4, 1, 2], [4, 2, 1]] {
    let mut hit = 0L
    for i, val in a {
      if exclude[i] || i == 4 || i == 5 {
        continue
      }
      let mut n = 0L
      let mut m = 0L
      for bit in [1, 2, 4] {
        if (val & bit) != 0 {
          n += 1L
        }
        if (b[i] & bit) != 0 {
          m += 1L
        }
      }
      if skip && n >= 2L {
        continue
      }
      if p[0] == 1 && p[1] == 2 {
        ref_time += n
        if n > m {
          missed += n - m
          both += m
        } else {
          extra += m - n
          both += n
        }
      }
      for j, bit in [1, 2, 4] {
        if (val & bit) != 0 && (b[i] & p[j]) != 0 {
          hit += 1L
        }
      }
    }
    if hit > correct {
      correct = hit
    }
  }
  {
    reference: ref_time,
    missed,
    false_alarm: extra,
    confusion: both - correct,
  }
}

///|
fn expand(masks : Array[Int32]) -> Array[Turn] {
  let lines = []
  for i, v in masks {
    for j, bit in [1, 2, 4] {
      if (v & bit) != 0 {
        lines.push({
          speaker: j.to_string(),
          start: i.to_int64(),
          stop: i.to_int64() + 1L,
        })
      }
    }
  }
  lines
}

///|
test "一千二百个录音全排列差分，含重叠、盲区和边界容差" {
  let mut seed = 473
  for trial in 0..<1200 {
    let a = []
    let b = []
    for _ in 0..<15 {
      seed = (seed * 169 + 31) % 32749
      a.push(seed % 8)
      b.push(seed / 8 % 8)
    }
    let skip = trial % 2 == 0
    let radius = if trial % 5 == 0 { 1 } else { 0 }
    let expected = brute(a, b, radius, skip)
    let areas : Array[Span] = [
      { start: 0L, stop: 4L, },
      { start: 6L, stop: 15L, },
    ]
    let r = score(
      expand(a),
      expand(b),
      areas,
      skip_overlap=skip,
      collar=radius.to_int64(),
    ).unwrap()
    assert_true(r.totals == expected)
    let mut total = 0L
    for d in r.faults {
      total += (d.span.stop - d.span.start) *
        (d.missed + d.false_alarm + d.confusion).to_int64()
    }
    assert_true(
      total == expected.missed + expected.false_alarm + expected.confusion,
    )
  }
}
