# turnscore

纯 MoonBit 的说话人分段评估库。把人工标注和机器给出的发言区间放到同一时间轴上，回答三个问题：哪两组标签代表同一个人、错了多少人时长、应该先复听哪一段。适合比较会议模型、复核客服录音标注、批量评估访谈数据。只接收区间与标签，不读取声音、不识别身份。

## 复现

在 MoonBit 1.0.0-rc3 的项目根目录执行以下命令。

```sh
moon check --target all --deny-warn
moon build --target all
moon test --target all
moon run cmd/main
```

示例录音 10 秒，甲乙重叠 2 秒。参考总人时长为 11 秒。漏检 2 秒、误报 1 秒、混淆 1 秒，DER 为 4/11，即 36.36%。复听清单列出第 4–7 秒和第 9–10 秒。更换 S1、S2 的名称不会改变总分。

## 最小调用

发布后执行 `moon add Rising1234Sun/turnscore`，使用方在 moon.pkg 的 import 中加入 `"Rising1234Sun/turnscore"`。示例对已知输入解包，外部数据请处理 Issue。

```mbt check
test {
  let r = @turnscore.score(
    [{speaker:"甲", start:0L, stop:9L}],
    [{speaker:"S0", start:1L, stop:9L}],
    [{start:0L, stop:10L}],
  ).unwrap()
  assert_true(r.totals.missed == 1L)
  assert_true(r.review()[0].span.stop == 1L)
}
```

## 口径

1. 使用统一刻度的 Int64 半开区间，约定非负且结束不超过 10^12。区间须非空。每侧最多 256 名说话人，标签区分大小写。先按同人合并相接、交叠或重复的区间。评估范围必须显式给定，空列表表示不评估任何时间。可指定多个窗口，自动取并集。
2. collar 是每个参考边界**单侧**排除长度，默认 0。例如毫秒刻度的 125L 对应每个边界共 250 毫秒。skip_overlap 可屏蔽两人以上同时说话的参考时刻。两种过滤都在匹配之前完成。超出窗口的假设不参与计分。
3. 按事件端点精确求共现矩阵，每份录音独立做一对一最大时长指派。行列依标签排序，平局按固定遍历次序，零重叠配对不列出。同分映射的具体错段可能不同。
4. 参考人数 r、机器人数 h、正确配对人数 c。漏检人数为 max(r−h,0)，误报人数为 max(h−r,0)，混淆人数为 min(r,h)−c。分别乘区间长度再求和，以总参考人时长为分母。DER 可以超过 100%。参考为空返回 None 并保留误报。
5. `report.review(gap=...)` 合并相邻的复听片段，按误差人时长从大到小排列。合并间隙不累计。跨录音时把多个报告的 totals 交给 `pool`，不要平均各文件的百分比。

## 验证与限制

覆盖 600 组小矩阵全排列对比、1,200 组按单刻度枚举的三人录音、静音、重叠和非连续区间。设边界数为 E、说话人数上限为 K，排序 O(E log E)，最坏累积 O(EK²)，全局匹配 O(K³)。保留有错误的区间与标签，长录音宜按文件处理。

评估定义参考 [pyannote.metrics](https://pyannote.github.io/pyannote-metrics/reference.html)。本库直接消费内存中的区间，未实现音频模型或 RTTM 文件解析。对比第三方分数前，须统一时间单位、边界宽度、重叠策略和评分范围。代码独立实现，Apache-2.0。
