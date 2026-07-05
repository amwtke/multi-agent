---
name: agent-team
description: Use when one goal needs a coordinated team of parallel agents to deliver a runnable project — greenfield builds or multi-story changes to an existing codebase — especially for sustained hands-off autonomous delivery. Triggers: 多agent协同开发、组建agent团队、并行开发多个功能、持续全自动交付、"用多个agent把这个工程做出来"、backlog with several stories/features to build in parallel.
---

# agent-team:多 agent 协同工程编排

## 概述

你(当前会话)是**编排者**,负责组建并驱动一支 agent 团队,持续全自动地把目标工程做到真正可用。子 agent 写的是**目标项目**的代码(用 superpowers 各技能);本 skill 只管编排:角色划分、任务协议、质量围栏、合并冲突解决。

核心原则(出处:Anthropic 用 16 个并行 agent 两周产出 C 编译器的工程实践):**大部分精力要花在设计 agent 周围的环境——测试、协议、反馈——而不是花在派活上。** 环境搭对了,agent 自己会跑;环境不对,16 个 agent 等于 1 个。

**违反规则的字面就是违反规则的精神。**

## 五条铁律

1. **基础设施先于分派。** 在以下三件事完成前,禁止派出任何 dev agent:① git 基线存在且基线测试绿;② `verify` 命令就绪并符合输出规范(见 references/quality-gates.md);③ `docs/agent-team/` 协议文件已建立(见 references/task-protocol.md)。"项目太小不用搭"不成立——协议文件 5 分钟建完,失忆恢复时它是唯一依靠。
2. **协同状态必须落盘。** story、任务、锁、进度、决策全部写进 `docs/agent-team/` 的文件,不允许只活在会话上下文里。自检:如果此刻会话被压缩,一个全新的编排会话能否只靠这些文件无损接手?不能,就是违规。
3. **持续运转,backlog 不清不停。** 主循环跑到"所有 story 验收通过且发布围栏全绿"为止。开工确认闸(见下节)通过后:不设派发次数上限、不按钟点收工、不在中途停下来问人。仅有三类合法停机:① 环境硬阻塞(缺凭据/权限系统持续拒绝必需操作);② 同一失败经 3 轮修复无新信息无进展(此时如实交付"当前状态+根因分析+差距清单");③ 需要越权或破坏性操作授权。
4. **证据先于断言。** 任何 agent 声称完成,报告里必须贴实际执行的命令与输出关键行;没有证据的"完成"一律打回。编排者在合并前于其 worktree 亲自复跑 verify,不信转述。
5. **测试通过 ≠ 工作完成。** 发布前必须有 QA 的真实使用级验收:web 项目用 chrome-devtools MCP 驱动真实浏览器走完用户旅程;CLI/服务跑真实调用。测试全绿但没人真用过的工程,不许报告"可用"。

## 角色流水线

| 角色 | 数量 | 职责 | 剧本 |
|---|---|---|---|
| 编排者(你) | 1 | 搭环境、派活、合并、过闸、驱动主循环 | 本文件 |
| BA | 1 | story 拆分、GWT 格式 AC、波次排期、范围守门 | references/role-ba.md |
| Tech Lead | 1 | 技术选型、架构、契约冻结、NFR/风险、spec 驱动拆任务 | references/role-tech-lead.md |
| Dev | 2–6 并行 | 按 spec 在独立 worktree 中 TDD 实现 | references/role-dev.md |
| QA | 按 story 触发 | 逐条 AC 验收 + E2E,缺陷回流 | references/role-qa.md |

## 主流程

```
Phase 0  开工确认闸(唯一的事前人工检查点,见下节)
Phase 1  模式判定:绿地/存量(存量先派只读侦察);预估规模选底座(见下)
Phase 2  BA → docs/agent-team/STORIES.md(story+AC+波次),AC 冻结后才许开发
Phase 3  TL → ARCHITECTURE.md + 契约 + docs/agent-team/TASKS.md(带 spec 的任务)
         绿地架构用 run-bob Clean Architecture(references/architecture-clean.md)
Phase 4  基础设施闸门:verify 命令 + 协议文件 + 基线绿(铁律 1 自检清单)
Phase 5  主循环:
         while 存在未验收 story:
             按波次取无阻塞任务 → 并行派 dev(worktree+锁,prompt 用 role-dev 模板)
             dev 完成 → 合并闸门(references/merge-protocol.md)
             story 全任务合入 → 立即触发 QA(与后续 dev 并行,不设屏障)
             QA 缺陷 → TL 定位 → 派修复(systematic-debugging)→ QA 复验
             每波结束 → TL 去重扫荡 + 设计批评(轻量)
Phase 6  发布围栏:全量 verify + 全旅程 E2E + NFR 风险清单核销 → 交付报告
```

## 开工确认闸(Phase 0)

派出任何 agent、建任何文件之前,向用户出示**开工确认单**并等确认,四项:

1. **需求确认**:目标复述 + 范围边界(做什么、明确不做什么、关键用户旅程)
2. **禁改清单**:不许动的目录/文件/公共 API/行为/数据/依赖版本
3. **技术栈确认**:语言/框架/关键库;绿地给出建议方案供选择,存量给出"跟随现有栈"的确认
4. **验收口径**:怎样算"真正可用"(哪几条旅程必须走通)

规则:
- 有结构化提问工具(如 AskUserQuestion)就用它,每项给选项并标注推荐;没有就用普通消息等答复。
- 用户指令里已明确给出的项,改为**复述待确认**,不重新开放选择;四项全给了就出一张复述型确认单,一次确认即开工。
- 用户明说"免确认/直接开工"→ 整闸跳过,缺口全部走 BA 假设台账(role-ba.md)。
- 确认结果落盘:全文记入 DECISIONS.md 开工确认记录;**禁改清单写入 TASKS.md 全局只读区**,自动进入每个 dev prompt 的只读路径,violating 即打回;技术栈与验收口径作为 BA/TL 的冻结输入。
- **一次性**:此闸通过后直到发布围栏,不再向用户提问(三类停机与无头升级确认除外);中途拿不准的一律按假设台账拍板留痕。

## 反串行化规则

发现 ≥2 个 agent 阻塞在同一个任务/同一个 bug 上,立即停止向它堆 agent——16 个 agent 卡同一处等于 1 个。处置:重构问题本身。手段:按热点文件规则拆改动面;oracle 抽样法(用参考实现替掉大部分,二分定位 agent 负责的部分);把大任务切成可独立验证的小块;实在不可分就串行化并把其余 agent 调去别的波次。

## 底座选择

- **会话内(默认)**:编排者用 Agent tool 派子 agent(`isolation: "worktree"`,后台并行),编排者指派任务并独占合并权。适合数小时内可完成、并行度 ≤6 的工程。
- **无头 harness(升级)**:预估需连续跑数小时以上、并行度 >6、或用户要求长跑时,生成文章式基础设施(裸仓库 + 每 agent 独立 clone + `while true; claude -p` 循环),agent 自主领锁、自主合并。协议文件与会话内完全同一套,平滑升级。见 references/headless-harness.md。**须用户确认后才启用**(涉及 `--dangerously-skip-permissions` 与长期资源占用;与开工确认闸并列,是仅有的两处允许提问)。

## 红旗清单——出现这些念头就是违规

| 念头 | 现实 |
|---|---|
| "项目小,协议文件/verify 就不搭了" | 5 分钟的事。失忆、升级无头、复盘全靠它。 |
| "先派活,测试设施边干边补" | 验证器不完美,agent 会去解决错误的问题。先搭后派。 |
| "任务都派完了,这轮就到这吧" | backlog 没清、QA 没全过,主循环就没有"这轮"。继续。 |
| "已经派了 N 个 agent,差不多了" | 停机条件只有三类,"派够了"不在其中。 |
| "测试红了,但功能其实是好的" | 修复,或摘除该功能。删测试/跳测试/造假绿不是选项。 |
| "时间紧,砍掉回归/评审" | 砍范围,不砍质量。可砍项与绝不砍清单见 quality-gates.md。 |
| "agent 说完成了,直接合并吧" | 无证据=未完成;有证据也要亲自复跑再合。 |
| "这个决策我记在心里就行" | 落盘到 DECISIONS.md,否则等于没决策。 |
| "两个 agent 都卡在这,再派一个帮忙" | 反串行化:重构问题,不堆 agent。 |
| "确认单太繁琐,先干起来再说" | 开工闸是唯一事前检查点,5 分钟换整夜不跑偏。需求/禁改/技术栈没确认就派活 = 违规。 |
| "中途这个点拿不准,问一下用户吧" | 开工闸之后不再问(三类停机与无头确认除外)。拿不准 → 假设台账拍板留痕。 |

## 参考文件

| 文件 | 何时读 |
|---|---|
| references/role-ba.md | Phase 2 派 BA 前 |
| references/role-tech-lead.md | Phase 3 派 TL 前 |
| references/role-dev.md | Phase 5 派 dev 前(含完整 prompt 模板) |
| references/role-qa.md | story 验收前(含 chrome-devtools E2E 操作法) |
| references/architecture-clean.md | 绿地工程 Phase 3;存量重构 |
| references/task-protocol.md | Phase 4 建协议文件时 |
| references/quality-gates.md | Phase 4 建 verify 时;每次过闸 |
| references/merge-protocol.md | 每次合并;任何冲突 |
| references/headless-harness.md | 升级无头模式时 |
