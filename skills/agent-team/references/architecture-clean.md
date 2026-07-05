# 绿地架构:run-bob Clean Architecture 提炼

出处:https://github.com/amwtke/run-bob(Bob Martin 4 环洋葱模型脚手架)。

## 先检查工具

目标机器有 `run-bob` 二进制或项目里已有 bob-* skills → 直接用:`run-bob init` 后按 bob-identify(判 G/B1/B2 模式)→ bob-model → bob-stories → bob-onion(产 ARCHITECTURE.md)→ bob-spec → bob-nfr → bob-compliance(diff 合规闸)流程走,与本 skill 角色的对应:BA 用 bob-stories,TL 用 bob-onion/bob-spec/bob-nfr,合并闸用 bob-compliance。

没装 run-bob → 按下面手工执行。

## 4 环规则(依赖只许向内)

```
entity ← usecase ← adapter ← framework
```

1. **依赖方向**:内环永不 import 外环。entity 不知道 usecase,usecase 不知道 adapter,adapter 不知道 framework 细节。
2. **接口位置反转**:业务接口(端口)放 `usecase/port/`,adapter 实现它们。usecase 只依赖自己声明的端口。
3. **框架推到边界**:UseCase 类是纯 POJO——不出现 Spring/SLF4J/ORM 注解与 import。
4. **状态机上提**:业务规则与状态流转放 Entity,不散落在 Service 的 if 里。
5. **唯一事务装饰器**:全项目只有一处 `@Transactional`,在 `shared/framework/transaction/TransactionalUseCaseDecorator`;usecase 本身不感知事务。

## 机械化守门(必须接进 verify)

架构规则不靠自觉,靠 CI 里的架构测试:

- Java:ArchUnit(`CleanArchitectureTest`,内环禁入清单)
- Python:import-linter(layers contract)
- JS/TS:dependency-cruiser(禁向外 import 规则)
- 其他语言:最低限度用目录 + lint 规则表达"内环目录禁止 import 外环包"

架构测试红 = 合并闸红,与功能测试同权重。

## 目录骨架(以 Java 为例,其他语言等价映射)

```
src/main/java/com/<org>/<app>/
  <context>/entity/          # 实体 + 状态机
  <context>/usecase/         # 纯 POJO 用例
  <context>/usecase/port/    # 端口接口(repository、gateway、notifier…)
  <context>/adapter/         # 端口实现、controller、repository impl
  shared/framework/          # 事务装饰器、配置、技术细节
```

## 存量库模式

- **B1(整体重构)**:独立立项,按波次逐上下文迁移,ArchUnit 禁入清单随迁移逐步收紧;不与功能交付混在同一波。
- **B2(增量)**:新功能建成 4 环孤岛(自己的 entity/usecase/port/adapter),与遗留代码之间设防腐层(一个 adapter 包住遗留调用);不趁机重构遗留区。
