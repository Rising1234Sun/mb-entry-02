///|
test "静音不计算比率，保留误报并按间隔合并复听窗口" {
  let out = score_recording(
    (
      #|{"reference":[],"hypothesis":[["甲","1","3"],["甲","4","5"]],"windows":[["0","6"]],"gap":"1"}
    ),
  ).unwrap()
  assert_true(
    out ==
    {
      "mapping": [],
      "reference": "0",
      "missed": "0",
      "false_alarm": "3",
      "confusion": "0",
      "der": null,
      "review": [
        { "start": "1", "stop": "5", "error_time": "3", "segments": 2 },
      ],
    },
  )
}

///|
test "非零容差和忽略重叠共同作用，Unicode 标签按原样输出" {
  let out = score_recording(
    (
      #|{"reference":[["甲","0","8"],["乙","4","12"]],"hypothesis":[["X","0","8"],["Y","4","12"]],"windows":[["0","12"]],"collar":"1","skip_overlap":true}
    ),
  ).unwrap()
  assert_true(
    out ==
    {
      "mapping": [["乙", "Y"], ["甲", "X"]],
      "reference": "4",
      "missed": "0",
      "false_alarm": "0",
      "confusion": "0",
      "der": 0,
      "review": [],
    },
  )
}

///|
test "有错且有参考时，错误率是可直接读取的数字" {
  let out = score_recording(
    (
      #|{"reference":[["A","0","4"]],"hypothesis":[["x","1","4"]],"windows":[["0","4"]]}
    ),
  ).unwrap()
  assert_true(
    out ==
    {
      "mapping": [["A", "x"]],
      "reference": "4",
      "missed": "1",
      "false_alarm": "0",
      "confusion": "0",
      "der": 0.25,
      "review": [
        { "start": "0", "stop": "1", "error_time": "1", "segments": 1 },
      ],
    },
  )
}

///|
test "区分两侧标注错误，拒绝无效选项或缺少评估范围" {
  let bad = score_recording(
    (
      #|{"reference":[],"hypothesis":[["x","3","2"]],"windows":[["0","6"]]}
    ),
  )
  assert_true(bad == Err("hypothesis 的第 0 号发言区间或标签无效"))
  for
    text in [
      (
        #|{"reference":[],"hypothesis":[]}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[],"gap":"-1"}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[],"skip_overlaps":true}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[["0","1","2"]]}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[],"collar":null}
      ),
      (
        #|{"reference":[],"hypothesis":[],"windows":[],"windows":[]}
      ),
    ] {
    assert_true(score_recording(text) is Err(_))
  }
}
