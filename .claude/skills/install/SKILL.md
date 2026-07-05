---
name: install
description: Use when the user wants to install, update, or uninstall this repository's Claude Code skills globally — 安装/更新/卸载本仓库技能到全局(~/.claude/skills),typically right after cloning or pulling github.com/amwtke/multi-agent.
---

# install:把本仓库的技能装到全局

本 skill 是 `install.sh` 的包装,只在本仓库目录内可用(项目级)。真正的安装动作全部由脚本完成,不要绕过脚本手工建链接。

## 步骤

1. **定位仓库根**:找到同时含 `install.sh` 与 `skills/` 的目录(通常就是当前仓库根;不在根目录时向上查找)。
2. **按参数执行**:

| 用户意图 / args | 命令 |
|---|---|
| 安装(默认,symlink,跟随仓库更新) | `./install.sh` |
| `copy` — 复制安装,冻结快照 | `./install.sh --copy` |
| `uninstall` — 卸载 | `./install.sh --uninstall` |
| `update` — 更新已装技能 | `git pull`;若此前是 copy 安装再跑一次 `./install.sh --copy`(symlink 安装 pull 后即生效,无需重装) |

3. **验证并报告**:`ls -l ~/.claude/skills/` 确认每个技能的链接/目录存在(symlink 应指向本仓库 `skills/` 下对应目录),向用户报告装了哪些技能、何种模式,并提醒:新装技能在新会话中生效。

## 注意

- 脚本遇到同名**真实目录**会先备份成 `*.bak.<时间戳>` 再安装,不会静默覆盖;报告时把备份路径告诉用户。
- 本 skill 自身(`.claude/skills/install/`)是项目级的,不会被装到全局——离开本仓库目录它就不可见,这是有意设计(名字太通用,避免在其他项目误触发)。
