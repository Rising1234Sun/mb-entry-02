///|
fn exhaustive(
  w : Array[Array[Int64]],
  row : Int32,
  used : Array[Bool],
) -> Int64 {
  if row == w.length() {
    return 0L
  }
  let mut best = 0L
  for j in 0..<w.length() {
    if !used[j] {
      used[j] = true
      let total = w[row][j] + exhaustive(w, row + 1, used)
      used[j] = false
      if total > best {
        best = total
      }
    }
  }
  best
}

///|
test "贪心选首人会损失重叠时长" {
  assert_true(assign([[9L, 8L], [8L, 0L]]) == [1, 0])
  assert_true(assign([]) == [])
}

///|
test "六百组小方阵与全排列逐一对照" {
  let mut seed = 851
  for trial in 0..<600 {
    let n = 1 + trial % 6
    let w = Array::makei(n, _ => Array::make(n, 0L))
    for row in w {
      for i in 0..<n {
        seed = (seed * 157 + 137) % 32771
        row[i] = (seed % 19).to_int64()
      }
    }
    let plan = assign(w)
    let mut total = 0L
    for i, j in plan {
      total += w[i][j]
    }
    plan.sort()
    for i, c in plan {
      assert_true(i == c)
    }
    assert_true(total == exhaustive(w, 0, Array::make(n, false)))
  }
}
