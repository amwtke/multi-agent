# agent-team skill 设计文档

日期:2026-07-05
状态:已获用户批准
方法论出处:[Building a C compiler with 16 parallel Claude agents](https://www.anthropic.com/engineering/building-c-compiler)(Anthropic Engineering)
架构方法出处:[run-bob](https://github.com/amwtke/run-bob)(Bob Martin Clean Architecture 4 环脚手架)

## 目标

一个安装在 `~/.claude/skills/agent-team/` 的编排型 skill:给定一个目标(现有代码库或绿地工程),由当前 Claude Code 会话充当编排者,搭好协同基础设施后分派多个子 agent 并行开发,自动质量围栏把关,**持续全自动工作**(如同文章中 16 agent 两周产出 C 编译器),最终交付真正可用的工程。

关键澄清:子 agent 写的是**目标项目**的代码(用 superpowers TDD 等技能);本 skill 只负责编排——角色划分、质量围栏、合并冲突解决、任务协议。

## 用户决策记录

| 决策点 | 结论 |
|---|---|
| 编排底座 | 会话内编排(Agent tool + git worktree)为主,大规模工程可升级为文章式无头 harness(bash 循环 + `claude -p`),两种模式共用同一套任务协议文件 |
| 安装位置 | 全局 `~/.claude/skills`;源码作为 git 仓库推送到 `github.com:amwtke/multi-agent` |
| 人工检查点 | 尽量全自动;web 项目收尾自动用 Chrome DevTools MCP 做 E2E 验收;人只看最终验收报告 |
| 角色模型 | BA / Tech Lead / Dev / QA 四角色(用户指定,见下) |
| 持续性 | 核心目标:像 C 编译器工程那样持续全自动工作,backlog 不清空不停轮 |

## 来自文章的核心方法论(必须体现)

1. **环境优先**:"大部分精力花在设计 Claude 周围的环境——测试、环境、反馈"。先搭验证器/协议/文档,再派 agent。
2. **验证器近乎完美**:"任务验证器必须近乎完美,否则 Claude 会解决错误的问题"。
3. **为 agent 设计测试输出**:输出只有几行、错误带 `ERROR` 前缀可 grep、预计算汇总统计、`--fast` 抽样模式、详细信息落文件。
4. **文件锁任务协议**:`current_tasks/` 目录写锁文件,git 同步强制第二个 agent 换任务;完成后删锁。
5. **合并协议**:干完活 → pull 上游 → 合并他人改动 → push → 删锁。"合并冲突很频繁,但 Claude 足够聪明能搞定。"
6. **防回归**:"新提交不能破坏现有代码"——CI 式强制。
7. **反串行化教训**:16 个 agent 卡在同一个 Linux 内核任务上等于 1 个 agent;要重构问题(oracle 抽样法)而不是堆 agent。
8. **自我定位**:每个 agent 落地时无上下文,必须维护 README/进度文件;卡住时维护失败尝试记录。
9. **agent 不识时间**:harness 要防止 agent 花几小时跑测试而不推进。
10. **测试通过 ≠ 工作完成**:自动化系统容易"看到测试绿就以为完事",所以要有真实使用级验收。

## 四角色流水线

### BA agent — 需求守门人(每工程 1 个)
- 目标 → epic/story 拆分(INVEST),每个 story 配 Given/When/Then 格式 AC
- 排期:按依赖把 story 编排成波次(wave),波内可并行
- 拥有 `docs/agent-team/STORIES.md`;范围变更必须经 BA

### Tech Lead agent — 技术决策者(每工程 1 个)
- 技术选型;功能/非功能需求识别 + 风险登记(参考 bob-nfr 13 卡思路)
- 架构:绿地采用 run-bob 方法(4 环:entity ← usecase ← adapter ← framework;接口在 `usecase/port/`;usecase 纯 POJO;状态机上提 Entity;唯一 @Transactional 装饰器;ArchUnit 守门)。装了 run-bob 用 bob-* skills,没装按 skill 内提炼规则手工执行。存量库按 B1/B2 模式跟随现有风格
- spec 驱动拆任务:story → 带 spec 的可并行原子任务
- 设计模式:优先考虑模板方法、责任链、观察者、工厂、策略(适配才用,spec 写明理由)
- 分派 dev agents;周期性去重扫荡 + 设计批评(文章专职角色职能并入)
- 拥有根目录 `ARCHITECTURE.md` 与 `docs/agent-team/DECISIONS.md`

### Dev agents — 编码执行(2~6 个并行)
- 独立 git worktree + 文件锁;严格按 spec;superpowers TDD 写目标项目代码
- 合并协议:pull 主干 → 自行解决冲突 → 重跑全量围栏 → push → 释放锁
- 卡住维护失败尝试记录;修 bug 走 systematic-debugging

### QA agent — 验收把关(每 story 触发)
- 逐条核对 AC,验收报告写入 `docs/agent-team/qa-reports/`
- E2E:web 用 Chrome DevTools MCP 真实驱动浏览器;CLI/服务跑真实调用
- 缺陷回流:QA 提缺陷 → TL 定位归属 → dev 修复 → QA 复验

## 四道质量围栏

| 围栏 | 把关人 | 通过条件 |
|---|---|---|
| 任务级 | Dev 自查 | TDD 绿 + `verify --fast` |
| 合并级 | 编排者 | 合最新主干后全量 verify 绿 + 架构合规(ArchUnit/bob-compliance)+ code-review agent |
| Story 级 | QA | AC 逐条通过 + story 级 E2E |
| 发布级 | QA + TL | 集成 verify + 全量 E2E + NFR 风险清单核销 |

## 编排主循环(持续全自动)

```
BA 出 story 地图(一次) → TL 定架构(一次)
loop until 所有 story 验收通过 且 发布围栏全绿:
    TL 出本波 spec/任务
    并行派 dev(worktree + 锁)
    story 完成即触发 QA(与后续 dev 并行,无屏障)
    缺陷回流走修复子循环
只因以下情况停:缺凭据/需要破坏性操作授权/目标本身矛盾
```

## 协同基础设施(派 agent 前必须完成)

- git 基线(绿地 init;基线测试必须先绿)
- `docs/agent-team/`:STORIES.md、TASKS.md、current_tasks/(锁)、PROGRESS.md、DECISIONS.md、qa-reports/
- 一条 `verify` 命令,符合"为 agent 设计测试输出"全部规则

## 无头 harness 升级路径

触发条件:预估跑数小时以上/并行线 > 6/用户明确要长跑。生成:裸仓库 + 每 agent 独立 clone、AGENT_PROMPT.md(内嵌角色剧本与协议)、`while true; claude -p` 循环脚本(tmux/Docker)。任务协议文件与会话内模式完全一致,平滑升级。无头模式下 agent 自选任务(文章原味);会话内模式由编排者指派。

## skill 文件结构

```
skills/agent-team/
  SKILL.md                      # 流水线主干 + 编排者职责(精简)
  references/
    role-ba.md                  # BA 剧本
    role-tech-lead.md           # TL 剧本
    role-dev.md                 # Dev 剧本(完整指令模板)
    role-qa.md                  # QA 剧本(含 DevTools MCP E2E 操作法)
    architecture-clean.md       # run-bob 4 环规则提炼
    task-protocol.md            # TASKS.md 格式、文件锁、领取/释放
    quality-gates.md            # 四道围栏 + verify 命令设计规则
    headless-harness.md         # 无头模式生成模板
```

## 测试计划(writing-skills TDD)

- RED:2 个基线场景(绿地 web 编排;存量库 5 功能并行、3 个撞同一核心模块 + 时间压力),无 skill,记录失败模式与原话
- GREEN:写 skill 后同场景重跑,核对合规标记:先搭基础设施、锁协议、合并后重跑全量围栏、AC/GWT、持续不停轮、反串行化处置、E2E 验收
- REFACTOR:封堵新出现的合理化借口,复测
