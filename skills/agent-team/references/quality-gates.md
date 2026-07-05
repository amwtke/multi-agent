# 质量围栏:四道闸 + verify 命令设计规范

## 四道闸

| 闸 | 把关人 | 通过条件 | 红了怎么办 |
|---|---|---|---|
| 任务级 | Dev 自查 | TDD 全绿 + `verify --fast` 绿 + 报告贴证据 | 不许交;卡住记失败尝试,3 轮无进展上报 |
| 合并级 | 编排者 | 合最新主干后**全量** verify 绿 + 架构合规检查(ArchUnit/bob-compliance/等价物)+ code-review agent 无正确性问题 | 按 merge-protocol 冲突三分类处置;修复或摘除,禁止带红合并 |
| Story 级 | QA | AC 逐条实测通过 + story 级 E2E + 报告落 qa-reports/ | 缺陷回流:TL 定位 → dev 修复 → QA 复验 |
| 发布级 | QA+TL | 干净环境冷启动照 README 一次成功 + 全旅程 E2E + NFR 风险清单逐项核销 + DECISIONS.md 假设台账随交付报告上报 | 回主循环,未过项即新任务 |

## verify 命令设计规范(为 agent 而写,不是为人)

派 dev 前必须存在一条 `verify` 命令(脚本/make target/现有 CI 入口皆可),规范全部来自文章实测教训:

1. **输出 ≤ 20 行**。细节全部落日志文件并在末行打印路径。agent 的上下文是稀缺资源,几千行测试输出是污染。
2. **错误一行一条,前缀 `ERROR`,原因同行**——保证 `grep ERROR` 一次拿全。
3. **预计算汇总**:`PASS 142 FAIL 3 SKIP 1` 直接打出来,别让 agent 自己数。
4. **`--fast` 模式**:随机抽样 1%~10%,秒级/分钟级出结果。agent 不识时间,没有 fast 模式它会开心地花几小时跑全量而不推进(文章原话级教训)。
5. **退出码诚实**:绿 0 红非 0,永不"警告但退出 0"。
6. **进度打印要吝啬**:长任务低频打点,不刷屏。

骨架:

```bash
#!/usr/bin/env bash
# scripts/verify [--fast]
set -uo pipefail
LOG=".agent-team/verify-$(date +%s).log"; mkdir -p .agent-team
if [ "${1:-}" = "--fast" ]; then SCOPE=$(fast_sample); else SCOPE=$(full_suite); fi
run_tests "$SCOPE" > "$LOG" 2>&1
pass=$(grep -c '^ok' "$LOG"); fail=$(grep -c '^not ok' "$LOG")
grep '^not ok' "$LOG" | head -20 | sed 's/^not ok/ERROR/'
echo "PASS $pass FAIL $fail  (full log: $LOG)"
[ "$fail" -eq 0 ]
```

**验证器必须近乎完美**:agent 会不知疲倦地解决 verify 定义的问题——verify 错了,它会完美地解决错误的问题。基线必须先绿再派活;发现验证器本身有洞(测错东西、漏测关键路径),视同 P0 缺陷立刻修。

## 存量库补充规则

- **热点先特征化**:改任何遗留热点(状态机、核心 service)前,先为现有行为写特征化测试并确认全绿、单独 commit。它是"没改坏现状"的唯一证据,此后永久保持绿。
- **兼容性红线进 verify**:枚举持久化方式(ordinal 陷阱)、迁移只加可空列、序列化兼容——这类"上线即污染数据"的检查写成断言,不靠人眼。

## 时间压力下的取舍

**可砍**(记入交付说明):全量 verify 的运行频次(降为关键节点)、慢速静态检查(事后补)、低风险面的测试深度、性能打磨、重构与文档美化、整个功能(按发布单元整体砍)。

**绝不砍**:发布前最后一次全量 verify;热点特征化回归;权限/数据边界类测试;迁移兼容检查;触碰热点 diff 的评审;逐功能可回滚;"红了只有修复或摘除两条路"。

一句话:**砍范围,不砍改坏现状的探测能力。**

## 3 轮止损律

同一失败经 3 轮修复,无新信息且未过项不减少 → 停止对它烧钱。产出:当前状态 + 根因分析 + 差距清单,如实写进 PROGRESS.md 与交付报告。谎称完成是最严重违规。
