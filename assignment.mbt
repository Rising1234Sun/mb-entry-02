///|
/// 最大化共现时长。外层行列补零后形成方阵；代价为负的时长。
/// 零号列是增广树根。相同权重严格按输入序号选择，避免依赖散列顺序。
fn assign(weights : Array[Array[Int64]]) -> Array[Int32] {
  let n = weights.length()
  let u = Array::make(n + 1, 0L)
  let v = Array::make(n + 1, 0L)
  let owner = Array::make(n + 1, 0)
  let chain = Array::make(n + 1, 0)
  for i in 1..<(n + 1) {
    owner[0] = i
    let mut j = 0
    let slack = Array::make(n + 1, 9000000000000000000L)
    let visited = Array::make(n + 1, false)
    while owner[j] != 0 {
      visited[j] = true
      let row = owner[j]
      let mut best = 9000000000000000000L
      let mut next = 0
      for k in 1..<(n + 1) {
        if visited[k] {
          continue
        }
        let loss = 0L - weights[row - 1][k - 1] - u[row] - v[k]
        if loss < slack[k] {
          slack[k] = loss
          chain[k] = j
        }
        if slack[k] < best {
          best = slack[k]
          next = k
        }
      }
      for k in 0..<(n + 1) {
        if visited[k] {
          u[owner[k]] = u[owner[k]] + best
          v[k] = v[k] - best
        } else {
          slack[k] = slack[k] - best
        }
      }
      j = next
    }
    while j != 0 {
      let before = chain[j]
      owner[j] = owner[before]
      j = before
    }
  }
  let chosen = Array::make(n, -1)
  for j in 1..<(n + 1) {
    chosen[owner[j] - 1] = j - 1
  }
  chosen
}
