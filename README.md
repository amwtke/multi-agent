# multi-agent — `agent-team` skill

一个 Claude Code 编排型 skill:给定一个目标(现有代码库或绿地工程),由当前会话充当编排者,组建 **BA / Tech Lead / Dev / QA** 四角色 agent 团队,持续全自动并行开发,自动质量围栏把关,直到交付真正可用的工程。

方法论提炼自 Anthropic 工程实践 [Building a C compiler with 16 parallel Claude agents](https://www.anthropic.com/engineering/building-c-compiler):2000 个 Claude Code 会话、两周、16 个并行 agent 产出能编译 SQLite/Redis 的 Rust 版 C 编译器。其核心不是"多派 agent",而是**把精力花在设计 agent 周围的环境**——近乎完美的验证器、文件化任务协议、防回归合并规则。绿地架构方法采用 [run-bob](https://github.com/amwtke/run-bob)(Bob Martin Clean Architecture 4 环脚手架)。

## 安装

```bash
git clone git@github.com:amwtke/multi-agent.git
cd multi-agent && ./install.sh    # symlink 安装,跟随仓库更新
# ./install.sh --copy             # 复制安装,冻结快照
# ./install.sh --uninstall        # 卸载
```

也可以在仓库目录里打开 Claude Code 直接说 `/install`(项目级技能,clone 即可用,无需预装):`/install` 安装、`/install copy` 复制安装、`/install update` 更新、`/install uninstall` 卸载。安装是**本机用户级**(`~/.claude/skills`,本机所有项目可用);换机器重复上述步骤即可。

## 使用

在任意项目里对 Claude Code 说清目标并表达"用多个 agent 协同做出来",skill 会自动触发;也可显式要求使用 agent-team。

开工前有且只有一道人工检查点——**开工确认闸**:确认需求边界、禁改清单(不许动什么)、技术栈、验收口径,确认后全程不再打扰(在指令里说"免确认直接开工"可跳过,缺口由 BA 假设台账留痕)。之后的流程全自动:

```
BA 拆 story+AC+波次排期 → TL 定架构/冻结契约/spec 拆任务
→ 搭协同基础设施(verify 命令 + docs/agent-team/ 协议文件)
→ 主循环:并行派 dev(独立 worktree + 文件锁 + TDD)
         → 合并闸(全量回归+架构合规+评审)
         → story 完成即 QA 验收(逐条 AC + E2E)
         → 缺陷回流修复
→ 发布围栏:冷启动验证 + 全旅程 E2E(web 用 Chrome DevTools MCP 真实驱动浏览器)
```

backlog 不清空不停轮;人只在最后看带证据的交付报告(以及审计 agent 替你拍板的假设台账)。

## 核心机制(来自文章的实测教训)

| 机制 | 解决什么 |
|---|---|
| 五条铁律:基础设施先行、状态落盘、持续运转、证据先于断言、测试绿≠完成 | agent 团队最常见的五种自欺 |
| `docs/agent-team/` 协议文件 + `current_tasks/` 文件锁 | 协同状态可恢复、可升级无头模式、防任务撞车 |
| verify 命令规范(≤20 行输出、ERROR 可 grep、--fast 抽样) | 为 agent 而非为人设计的反馈;agent 不识时间 |
| 热点文件规则(只许末尾追加)+ 合并列车 + 冲突三分类 | 把必然冲突降级为可机械合并;语义冲突走裁决留痕 |
| 反串行化规则 | 16 个 agent 卡同一任务等于 1 个——重构问题,不堆 agent |
| 四道质量围栏(任务/合并/story/发布) | 新提交不能改坏现有代码;砍范围不砍质量 |
| 无头 harness 升级路径(裸仓库 + `while true; claude -p`) | 数小时以上/并行度>6 的长跑工程,与会话内共用同一套协议 |

## 目录

```
skills/agent-team/
  SKILL.md                      # 编排者主干:铁律、角色、主循环、红旗清单
  references/
    role-ba.md                  # BA:story/AC/排期/范围守门/假设台账
    role-tech-lead.md           # TL:侦察/架构/契约/NFR/spec 拆任务/模式决策
    role-dev.md                 # Dev:派发 prompt 模板(TDD/锁/热点/证据报告)
    role-qa.md                  # QA:逐条 AC 验收 + Chrome DevTools E2E 操作法
    architecture-clean.md       # run-bob 4 环规则提炼(含无 run-bob 的手工版)
    task-protocol.md            # 协议文件格式、文件锁、僵尸锁回收
    quality-gates.md            # 四道闸 + verify 设计规范 + 3 轮止损律
    merge-protocol.md           # 合并列车、热点规则、冲突三分类
    headless-harness.md         # 无头长跑模式搭建(须用户确认)
docs/                           # 设计文档
```

## 依赖

- Claude Code(子 agent 派发、git worktree 隔离)
- [superpowers](https://github.com/obra/superpowers) 插件:dev 写目标项目代码走 test-driven-development / systematic-debugging 等技能
- web 项目 E2E 验收:chrome-devtools MCP
- 绿地 Java 工程(可选):[run-bob](https://github.com/amwtke/run-bob)
