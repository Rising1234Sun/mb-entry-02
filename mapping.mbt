///|
/// 输入行是真值说话人，列为待测说话人。返回一对一最优匹配，忽略零重叠配对。
pub fn best_pairs(
  overlap : Array[Array[Int64]],
) -> Result[Array[(Int32, Int32)], Issue] {
  let rows = overlap.length()
  if rows == 0 {
    return Ok([])
  }
  let cols = overlap[0].length()
  let n = if rows > cols { rows } else { cols }
  if n > 256 {
    return Err(TooManySpeakers)
  }
  let w = Array::makei(n, _ => Array::make(n, 0L))
  for i, row in overlap {
    if row.length() != cols {
      return Err(BadMatrix)
    }
    for j, value in row {
      if value < 0L || value > 1000000000000L {
        return Err(BadMatrix)
      }
      w[i][j] = value
    }
  }
  let out = []
  for i, j in assign(w) {
    if w[i][j] > 0L {
      out.push((i, j))
    }
  }
  Ok(out)
}
