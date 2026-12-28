///|
test "时间转为微秒后精确相加，拒绝多余精度和越界" {
  assert_true(micros("0.000001") == Some(1L))
  assert_true(micros("0.1") == Some(100000L))
  assert_true(micros("1000000.000000") == Some(1000000000000L))
  for
    bad in [
      "", ".", "2.", "-1", "1e2", "0.1234567", "1000000.000001", "123456789123456789123456789",
    ] {
    assert_true(micros(bad) == None)
  }
}

///|
test "同名文件的不同声道各自匹配标签，合并重叠窗口并保留 UEM 顺序" {
  let truth = "; 参考\r\nSPEAKER m 2 0 1 <NA> <NA> A <NA> <NA>\r\nSPEAKER m 1 0 2 <NA> <NA> A <NA> <NA>"
  let detected = "SPEAKER m 1 0 2 <NA> <NA> x <NA> <NA>\nSPEAKER m 2 0 1 <NA> <NA> y <NA> <NA>"
  let out = score_files(truth, detected, "m\t2\t0  1\nm 1 0 2\nm 1 0.5 1.5").unwrap()
  guard out is Object(o) && o["recordings"] is Array(items) else {
    fail("缺少按文件拆分的结果")
  }
  assert_true(items.length() == 2)
  guard items[0] is Object(first) && first["result"] is Object(r) else {
    fail("缺少第一声道")
  }
  assert_true(first["channel"] == "2" && r["mapping"] == [["A", "y"]])
  assert_true(
    o["pooled"] ==
    {
      "reference": "3000000",
      "missed": "0",
      "false_alarm": "0",
      "confusion": "0",
      "der": 0,
    },
  )
}

///|
test "纯静音的额外发言也参与整体 DER，不平均分数" {
  let refdata = "SPEAKER a 1 0.01 0.1 <NA> <NA> 甲 <NA> <NA>"
  let hyp = "SPEAKER a 1 0.01 0.1 <NA> <NA> y <NA> <NA>\nSPEAKER b 1 0 0.02 <NA> <NA> y <NA> <NA>"
  let out = score_files(refdata, hyp, "a 1 0 1\nb 1 0 1").unwrap()
  guard out is Object(o) else { fail("没有汇总") }
  assert_true(
    o["pooled"] ==
    {
      "reference": "100000",
      "missed": "0",
      "false_alarm": "20000",
      "confusion": "0",
      "der": 0.2,
    },
  )
}

///|
test "UEM 限定计分范围，两个说话人同时发言分别计时" {
  let refdata = "SPEAKER m 1 0 4 <NA> <NA> A <NA> <NA>\nSPEAKER m 1 2 3 <NA> <NA> B <NA> <NA>"
  let out = score_files(refdata, "", "m 1 1 3").unwrap()
  guard out is Object(o) else { fail("没有汇总") }
  assert_true(
    o["pooled"] ==
    {
      "reference": "3000000",
      "missed": "3000000",
      "false_alarm": "0",
      "confusion": "0",
      "der": 1,
    },
  )
}

///|
test "文件、声道、持续时间或标注类型不合法时不能静默吞掉输入" {
  let area = "f 1 0 4"
  for
    bad in [
      "SPEAKER typo 1 0 1 <NA> <NA> x <NA> <NA>", "SPEAKER f 2 0 1 <NA> <NA> x <NA> <NA>",
      "SPEAKER f 1 0 0 <NA> <NA> x <NA> <NA>", "SPEAKER f 1 999999 2 <NA> <NA> x <NA> <NA>",
      "SPEAKER f 1 0 2 <NA> <NA> <NA> <NA> <NA>", "SPKR-INFO f 1 0 1 <NA> <NA> x <NA> <NA>",
      "SPEAKER f 1",
    ] {
    assert_true(score_files("", bad, area) is Err(_))
  }
  assert_true(score_files("", "", "f 1 2 2") is Err(_))
  assert_true(score_files("", "", "") is Err(_))
}
