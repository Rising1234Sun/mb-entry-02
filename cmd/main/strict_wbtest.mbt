///|
test "逐列校验全部时间输入，不把标签当作时间" {
  for
    text in [
      (
        #|{"reference":[["A","0","0x10"]],"hypothesis":[],"windows":[["0","20"]]}
      ),
      (
        #|{"reference":[],"hypothesis":[["A","1_6","19"]],"windows":[["0","20"]]}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[["0b10","20"]]}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[["0","20"]],"collar":"0x1"}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[["0","20"]],"gap":"1_0"}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[["0","20"]],"gap":"+2"}
      ),
    ] {
    assert_true(score_recording(text) is Err(_))
  }
  let x = score_recording(
    (
      #|{"reference":[["0x10","000","010"]],"hypothesis":[],"windows":[["0","20"]],"gap":"0"}
    ),
  ).unwrap()
  assert_true(x is Object(obj) && obj["reference"] == "10")
}

///|
test "参考语音全被重叠过滤时比率为空" {
  let x = score_recording(
    (
      #|{"reference":[["甲","0","3"],["乙","0","3"]],"hypothesis":[],"windows":[["0","3"]],"skip_overlap":true}
    ),
  ).unwrap()
  assert_true(x is Object(obj) && obj["der"] is Null && obj["reference"] == "0")
}

///|
test "RTTM 报错区分小数位过长与行内注释" {
  let extra = score_files(
    "SPEAKER f 1 0.1234567 0.1 <NA> <NA> x <NA> <NA>", "", "f 1 0 1",
  )
  let comment = score_files(
    "SPEAKER f 1 0 1 <NA> <NA> x <NA> <NA> ; inline", "", "f 1 0 1",
  )
  assert_true(extra is Err(e) && e.contains("六位"))
  assert_true(comment is Err(e) && e.contains("注释"))
}
