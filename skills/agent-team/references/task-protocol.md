# 任务协议:协同状态如何落盘

一切协同状态存于目标仓库 `docs/agent-team/`,git 就是同步总线。会话内与无头模式共用同一套文件——这是平滑升级的前提。

```
docs/agent-team/
  STORIES.md        # BA 拥有:story、AC、波次、状态
  TASKS.md          # TL 拥有:任务、spec 指针、所有权、状态
  specs/            # TL 拥有:每任务一份 spec 文件
  current_tasks/    # 锁目录:每个进行中任务一个锁文件
  PROGRESS.md       # 全员追加:干了什么、卡在哪、失败尝试
  DECISIONS.md      # 裁决与假设台账:技术决策、语义冲突裁决、BA 自主拍板
  qa-reports/       # QA 拥有:每 story 一份验收报告
```

## STORIES.md 格式

```markdown
# Stories

## 元信息
- 目标:<一句话>
- 发布单元:U1={S1,S2} U2={S3}   # 可交付的最小组合;砍范围按单元砍,禁止拆散单元交付
- 波次:W1=[S1] W2=[S2,S3]       # W1 必须是端到端最小闭环(walking skeleton)

## S1: <标题>  [状态: pending|in-dev|qa|accepted|blocked]  [波次: W1]
作为 <角色>,我要 <能力>,以便 <价值>。
### AC(冻结于 <commit>;改动须经 BA)
- AC1 Given <前置> When <动作> Then <可观察结果>
- AC2 Given <非法输入> When <动作> Then <明确的错误行为>
```

## TASKS.md 格式

```markdown
## T-S1-01: <标题>  [story: S1] [状态: open|claimed|merged|reworked]
- spec: docs/agent-team/specs/T-S1-01.md
- 分支: feat/t-s1-01        # 堆叠分支写明基座:base=feat/t-s1-02
- 依赖: 无 | T-xxx
- 可写路径: app/export/**, tests/export/**     # 所有权矩阵,第一道防冲突
- 只读: docs/**, scripts/**, requirements.txt  # 契约与设施对 dev 只读
- 热点: OrderService.java → 遵守热点文件规则(merge-protocol.md)
```

## 锁协议

- **领取**:创建 `current_tasks/T-S1-01.lock`,内容一行:`agent=<名> branch=<分支> claimed_at=<ISO时间>`,连同任务状态改为 claimed 一起 commit。
- **无头模式**:push 该 commit,git 拒绝(non-fast-forward)即说明别人先领了——pull 后换任务。这就是文章的"git 同步强制第二个 agent 换任务"。
- **会话内模式**:编排者指派任务,锁文件仍然要写——它是簿记与恢复依据,不是摆设。
- **释放**:任务合入主干后删除锁文件,与状态更新同 commit。
- **僵尸锁回收**:锁存在但对应分支超过一个自然工作周期无新 commit 且 PROGRESS.md 无该 agent 更新 → 编排者删锁、任务回 open,并在 PROGRESS.md 记录回收原因。

## PROGRESS.md 规则

- 追加式,禁止改写历史条目。每个 agent 每次收工前必须追加:`[时间] [agent] [任务] 完成了什么 / 卡在哪 / 下一步`。
- **卡住时必须记失败尝试**:"试过 X,失败因为 Y"——这是防止下一个 agent(或失忆后的自己)重蹈覆辙的唯一手段(文章:agent 卡住时维护失败尝试的 running doc)。

## DECISIONS.md 规则

三类条目,格式统一 `[日期] [类型] [决策人] 决策 + 理由`:
1. **技术决策**(TL):选型、模式选择、契约变更;
2. **语义冲突裁决**(编排者/TL):冲突处置的产品向决定,交付时显式上报用户确认;
3. **假设台账**(BA):需求模糊处的自主拍板,让用户能审计每一个替他做的决定。

## 自检(铁律 2)

新编排会话只读 `docs/agent-team/` + `git log`,能否回答:哪些 story 已验收?哪些任务进行中、谁在做、到哪一步?下一个该派什么?——三问有一问答不上,协议文件就是欠账,先补再派活。
