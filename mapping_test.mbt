///|
test "矩形配对和无交集情况" {
  assert_true(@turnscore.best_pairs([[4L], [10L], [2L]]).unwrap() == [(1, 0)])
  assert_true(@turnscore.best_pairs([[0L, 0L], [0L, 0L]]).unwrap() == [])
  assert_true(@turnscore.best_pairs([[1L], []]) is Err(BadMatrix))
  assert_true(@turnscore.best_pairs([[-1L]]) is Err(BadMatrix))
}
