# turnscore

纯 MoonBit 的说话人分段评估库。把人工标注和机器给出的发言区间放到同一时间轴上，回答三个问题：哪两组标签代表同一个人、错了多少人时长、应该先复听哪一段。适合比较会议模型、复核客服录音标注、批量评估访谈数据。只接收区间与标签，不读取声音、不识别身份。

[Mooncakes 0.3.0](https://mooncakes.io/docs/Rising1234Sun/turnscore) · [同版本源码与完整样例](https://github.com/Rising1234Sun/mb-entry-02/tree/v0.3.0)

以下演示命令在本模块根目录运行。要在自己的项目中引入库，请看下方的“最小调用”。

## 直接核对多份 RTTM 标注

假设一场会议有 5 秒参考语音，系统漏了开头 1 秒。只看这场会议，错误率为 20%。另一段录音没有人说话，系统却报告了 1 秒发言。把两份录音放在一起，正确的总错误率是 (1 + 1) / 5 = 40%。

下面三个文件是可编辑的合成标注。进入 GitHub 仓库根目录，在 Bash 或 Zsh 中运行

```sh
moon run cmd/main -- --rttm "$(cat examples/reference.rttm)" "$(cat examples/hypothesis.rttm)" "$(cat examples/regions.uem)"
```

程序依次读取[人工标注](https://github.com/Rising1234Sun/mb-entry-02/blob/v0.3.0/examples/reference.rttm)、[待测标注](https://github.com/Rising1234Sun/mb-entry-02/blob/v0.3.0/examples/hypothesis.rttm)和[评估窗口](https://github.com/Rising1234Sun/mb-entry-02/blob/v0.3.0/examples/regions.uem)的文本。查看 `recordings` 可以定位具体错误，`pooled.der` 为 0.4。静音段的 `der` 为 `null`，误报时长仍计入汇总。

| 文件 | 解析口径 |
| --- | --- |
| RTTM | 仅接收十列 SPEAKER 行。第 2、3 列是文件和声道，第 4、5 列是开始秒和持续秒数，第 8 列是说话人标签。 |
| UEM | 每行依次为文件、声道、开始秒和结束秒。重叠窗口取并集，允许只有窗口而没有任何发言的录音。 |

文件和声道共同确定一个计分单元。按首次出现在 UEM 的顺序输出，各单元独立匹配标签。RTTM 中出现未声明的文件或声道会返回行号。支持空行、分号开头的独立注释行、空格或制表符和 CRLF 换行。行末不要附加注释。混合类型的 RTTM 请先筛选 SPEAKER 行并填入明确的说话人标签，不能将 `<NA>` 作为人名。

秒数使用非负十进制数，最多六位小数，转为整数微秒后计分。最大结束时间为 1,000,000 秒。该模式保留重叠语音，边界容差和复听合并间隔为零。需要自定义时可用下方 JSON 或库接口。命令行会传递标注文本，适合不含敏感信息的小文件，受系统参数长度限制。

## 检查一段自己的会议标注

在 GitHub 仓库根目录执行以下命令。每次传入一段录音的 JSON 标注。第一条检查有插话的会议，第二条检查静音录音中的误报。

```sh
moon run cmd/main -- '{"reference":[["甲","0","6"],["乙","4","9"]],"hypothesis":[["S2","0","7"],["S1","7","10"]],"windows":[["0","10"]]}'
moon run cmd/main -- '{"reference":[],"hypothesis":[["S1","1","4"]],"windows":[["0","5"]]}'
```

第一条的参考人时长为 11，漏检 2、误报 1、混淆 1，`der` 约为 0.3636。先复听 `[4,7)`，再复听 `[9,10)`。第二条的 `der` 为 `null`，同时保留 3 个刻度的误报。

- `reference` 和 `hypothesis` 各行依次是标签、开始、结束。`windows` 给出计分范围，区间左闭右开。时间和间隔使用非空的十进制字符串，只允许 ASCII 数字 0 到 9，可保留前导零。标签不受这条数字格式限制。
- 可选参数 `collar` 和 `gap` 分别指定单侧容差和复听合并间隔，默认均为 `"0"`。设 `skip_overlap` 为 `true` 可忽略参考标注中的多人同时发言。如果所有参考语音都被过滤，分母为零，`der` 返回 `null`。
- `mapping` 依次给出参考标签和系统标签。`review` 按错误人时长降序排列，间隔内正确的时长不会计入 `error_time`。所有时长均以字符串输出。无效输入返回含 `error` 的 JSON，程序以非零状态退出。

示例只传入小段匿名标注。长记录或含敏感标签的材料宜从内存调用下方接口，避免将数据留在终端历史里。

## 复现

在 MoonBit 1.0.0-rc3 的项目根目录执行以下命令。

```sh
moon check --target all --deny-warn
moon build --target all
moon test --target all
moon run cmd/main
```

示例录音 10 秒，甲乙重叠 2 秒。参考总人时长为 11 秒。漏检 2 秒、误报 1 秒、混淆 1 秒，DER 为 4/11，即 36.36%。复听清单列出第 4–7 秒和第 9–10 秒。更换 S1、S2 的名称不会改变总分。

## 复现一个边界场景

两人同时发言时，参考标注和系统结果对重叠时间的判断可能不同。在“忽略参考重叠”用例里，排除参考重叠后，仍有 11 个刻度的参考人时长，漏检占 2 个刻度，误报占 1 个刻度，身份混淆为零。

在仓库根目录运行 `moon test usage_test.mbt`，核对[输入和预期结果](https://github.com/Rising1234Sun/mb-entry-02/blob/v0.3.0/usage_test.mbt)。该文件包含三个用例。

## 最小调用

在使用方项目根目录执行 `moon add Rising1234Sun/turnscore@0.3.0`，然后在 `moon.pkg` 的 import 列表中加入 `"Rising1234Sun/turnscore"`。示例直接解包已知输入，处理外部数据时请检查 `Issue`。

```mbt check
test {
  let r = @turnscore.score(
    [{speaker:"甲", start:0L, stop:9L}],
    [{speaker:"S0", start:1L, stop:9L}],
    [{start:0L, stop:10L}],
  ).unwrap()
  assert_true(r.totals.missed == 1L)
  assert_true(r.review()[0].span.stop == 1L)
  assert_true(r.review_checked(gap=0L) == Some(r.review()))
  assert_true(r.review_checked(gap=-1L) == None)
}
```

外部输入请用 `report.review_checked(gap=...)`。它要求间隔非负，负数返回 `None`，合法但没有错段时返回 `Some([])`。JSON 命令行同样拒绝负间隔。原有的 `review` 保留兼容行为，负值会逐段列出，零会合并相邻片段。两种方式都不会改变评分。

## 口径

1. 使用统一刻度的 Int64 半开区间，约定非负且结束不超过 10^12。区间须非空。每侧最多 256 名说话人，标签区分大小写。先按同人合并相接、交叠或重复的区间。评估范围必须显式给定，空列表表示不评估任何时间。可指定多个窗口，自动取并集。
2. collar 是每个参考边界**单侧**排除长度，默认 0。例如毫秒刻度的 125L 对应每个边界共 250 毫秒。skip_overlap 可屏蔽两人以上同时说话的参考时刻。两种过滤都在匹配之前完成。超出窗口的假设不参与计分。
3. 按事件端点精确求共现矩阵，每份录音独立做一对一最大时长指派。行列依标签排序，平局按固定遍历次序，零重叠配对不列出。同分映射的具体错段可能不同。
4. 参考人数 r、机器人数 h、正确配对人数 c。漏检人数为 max(r−h,0)，误报人数为 max(h−r,0)，混淆人数为 min(r,h)−c。分别乘区间长度再求和，以总参考人时长为分母。DER 可以超过 100%。参考为空返回 None 并保留误报。
5. `report.review(gap=...)` 合并相邻的复听片段，按误差人时长从大到小排列。合并间隙不累计。跨录音时把多个报告的 totals 交给 `pool`，不要平均各文件的百分比。

## 验证与限制

覆盖 600 组小矩阵全排列对比、1,200 组按单刻度枚举的三人录音、静音、重叠和非连续区间。设边界数为 E、说话人数上限为 K，排序 O(E log E)，最坏累积 O(EK²)，全局匹配 O(K³)。保留有错误的区间与标签，长录音宜按文件处理。

核心库直接接收内存区间，仓库中的命令行示例负责解析标注文本。没有音频模型，也不读取原始录音。

## 参考范围与许可

RTTM 和 UEM 字段顺序参考 [dscore 的格式说明](https://github.com/nryant/dscore#v-file-formats)（[BSD-2-Clause](https://github.com/nryant/dscore/blob/master/LICENSE)）。本示例单独按文件与声道分组，解析与汇总逻辑均由 MoonBit 实现，未引入该工具代码。

[pyannote.metrics](https://github.com/pyannote/pyannote-metrics) 采用 [MIT 许可](https://github.com/pyannote/pyannote-metrics/blob/main/LICENSE)。本库参考其[说话人分段评估定义](https://pyannote.github.io/pyannote-metrics/reference.html)，并用它独立核对评分。turnscore 的 MoonBit 代码独立实现，采用 [Apache-2.0](https://github.com/Rising1234Sun/mb-entry-02/blob/v0.3.0/LICENSE)，未移植或捆绑该项目的源码，运行时无需 Python。

对照两个工具时应统一时间单位、计分窗口和重叠策略。以毫秒为单位，turnscore 的 `collar=125L` 从参考边界左右各排除 125 毫秒，对应 pyannote.metrics 4.3.0 的总宽度 250 毫秒。使用该版本对照 320 组合成标注，参考人时长、漏检、误报和混淆共 1,280 个时长分量均一致。对照仅覆盖所测标注，不衡量真实录音的识别准确率。
