# 基于 Jenkins 与 Docker Compose 的 Web 服务自动化部署系统

## 1. 项目简介

本项目是基于 Linux、Git、Jenkins、Docker、Docker Compose
和 Shell 实现的单节点 Web 服务自动化部署实践项目。

项目使用 Jenkins Pipeline 管理 CI/CD 流程，实现代码检出、
配置校验、镜像构建、临时容器测试、正式部署、HTTP 健康检查、
版本验证、故障诊断及上一镜像版本回滚。

项目采用 Nginx 静态网站作为部署对象，重点研究应用发布流程
的自动化、可追踪性以及故障恢复机制。

## 2. 项目背景

传统的手工部署通常需要运维人员登录服务器，手动执行代码更新、
配置修改、服务启动以及部署检查等操作。

手工部署可能存在以下问题：

- 部署步骤重复，容易出现人为操作失误。
- 不同人员执行的部署流程不一致。
- 部署版本缺少统一记录。
- 错误版本可能直接进入运行环境。
- 服务部署失败后缺少自动恢复机制。
- 故障现场缺少统一的诊断记录。

针对这些问题，本项目通过 Jenkins 流水线和 Shell 脚本
实现标准化部署流程，并对关键阶段进行自动检查。

## 3. 技术栈

| 技术 | 项目中的作用 |
|---|---|
| Ubuntu Linux | 提供应用运行与构建环境 |
| Git | 管理项目源代码和提交历史 |
| Jenkins | 调度并记录 CI/CD 流水线 |
| Jenkinsfile | 使用代码定义流水线 |
| Docker | 构建镜像并运行容器 |
| Docker Compose | 管理正式服务运行配置 |
| Nginx | 提供静态 Web 服务 |
| Bash Shell | 实现校验、测试、部署和回滚 |
| curl | 验证 HTTP 服务及版本信息 |
| JSON | 保存应用版本信息 |

## 4. 系统架构

项目采用单节点实验架构，Jenkins 和 Docker 运行在同一台
Ubuntu 虚拟机中。

```text
开发人员
    |
    | git push
    v
远程 Git 仓库
    |
    | checkout
    v
Jenkins Pipeline
    |
    +---- 项目配置校验
    |
    +---- Docker 镜像构建
    |
    +---- 临时容器测试
    |          |
    |          +---- 18135:80
    |
    +---- Shell 部署脚本
               |
               v
         Docker Compose
               |
               v
          Docker Engine
               |
               v
          ops-web 容器
               |
               +---- 8135:80
               |
               v
             Nginx
```

### 端口规划

| 端口 | 用途 |
|---|---|
| 8080 | Jenkins 管理页面 |
| 8135 | 正式 Web 服务 |
| 18135 | 临时容器测试 |
| 80 | 容器内部 Nginx 服务 |

当前使用 Jenkins 手动触发构建，流水线启动后自动执行
构建、测试和部署操作。

## 5. CI/CD 流水线设计

流水线采用 Declarative Pipeline 实现。

| 阶段 | 功能 |
|---|---|
| Checkout | 获取远程 Git 仓库代码 |
| Validate | 检查必要文件及配置 |
| Write Version | 生成本次构建版本信息 |
| Build Image | 构建 Docker 镜像 |
| Test Image | 启动临时容器并执行烟雾测试 |
| Deploy | 使用 Docker Compose 部署正式服务 |
| Verify | 验证正式服务并保存发布结果 |

### CI：持续集成

```text
代码检出
    ↓
项目校验
    ↓
生成版本信息
    ↓
构建 Docker 镜像
    ↓
临时容器运行测试
```

任意 CI 阶段失败，流水线停止后续部署，
避免错误镜像替换正式服务。

### CD：持续部署

```text
读取当前运行镜像
    ↓
记录上一版本
    ↓
部署新镜像
    ↓
执行 HTTP 烟雾测试
    ↓
验证应用版本
    ↓
更新部署状态
```

部署脚本保护范围内的部署或验证操作失败时，
自动收集诊断信息并尝试恢复上一版本。

## 6. 项目目录结构

```text
jenkins-docker-cicd/
├── Jenkinsfile
├── Dockerfile
├── compose.yaml
├── .dockerignore
├── .gitignore
├── README.md
├── web/
│   ├── index.html
│   ├── health
│   └── version.json
├── nginx/
│   └── default.conf
├── scripts/
│   ├── validate.sh
│   ├── smoke-test.sh
│   ├── deploy.sh
│   ├── rollback.sh
│   └── collect-diagnostics.sh
└── docs/
    ├── architecture.md
    ├── deployment.md
    ├── rollback.md
    └── troubleshooting.md
```

### Shell 脚本职责

| 脚本 | 功能 |
|---|---|
| validate.sh | 发布前项目文件及配置校验 |
| smoke-test.sh | HTTP 健康检查与版本验证 |
| deploy.sh | 控制部署流程及失败处理 |
| rollback.sh | 恢复上一版本镜像 |
| collect-diagnostics.sh | 收集故障诊断信息 |

## 7. 环境要求

- Ubuntu 24.04
- Git
- Bash
- Docker Engine
- Docker Compose V2
- Jenkins
- Java 21
- Python 3
- curl

Jenkins 执行用户需要具备调用 Docker 的权限。

当前为个人实验环境，Jenkins 与 Docker 位于同一节点。
Docker 用户组具有较高权限，不建议直接将该权限模型
应用于生产环境。

## 8. 部署方法

### 8.1 获取项目

```bash
git clone <仓库地址>
cd jenkins-docker-cicd
```

### 8.2 检查项目

```bash
chmod +x scripts/*.sh

./scripts/validate.sh
```

### 8.3 构建镜像

当前手工示例使用 manual-v2 版本。
构建前需要确认 web/version.json 中的版本与镜像标签一致。

```bash
cat web/version.json

docker build -t ops-web:manual-v2 .
```

### 8.4 手动部署

在独立实验环境中执行：

```bash
./scripts/deploy.sh ops-web:manual-v2
```

### 8.5 验证服务

```bash
docker compose ps

curl -fsS http://127.0.0.1:8135/health

curl -fsS http://127.0.0.1:8135/version.json
```

健康接口正常时返回：

```text
ok
```

### 8.6 Jenkins 自动化部署

1. 在 Jenkins 中创建 Pipeline 任务。
2. 选择 Pipeline script from SCM。
3. 配置 Git 仓库地址。
4. 配置 main 分支。
5. 将 Script Path 设置为 Jenkinsfile。
6. 点击 Build Now。
7. 查看流水线运行状态和控制台日志。
8. 验证正式服务及版本信息。

## 9. 健康检查与版本管理

### 9.1 健康检查

项目提供以下 HTTP 接口：

| 接口 | 功能 |
|---|---|
| / | Web 首页 |
| /health | 服务健康检查 |
| /version.json | 应用版本查询 |

采用两层健康检查：

- Docker 容器内部健康检查。
- 宿主机 HTTP 烟雾测试。

容器内部检查用于判断 Nginx 是否能够正常响应。

宿主机 HTTP 测试额外验证端口映射、响应内容及版本信息。

### 9.2 镜像版本管理

Jenkins 使用构建编号与 Git 提交短哈希生成镜像标签。

格式：

```text
ops-web:构建编号-Git短哈希
```

示例：

```text
ops-web:15-a4f28c1
```

对应的版本接口示例：

```json
{
  "version": "ops-web:15-a4f28c1",
  "build": "15",
  "commit": "a4f28c1"
}
```

通过对比 Jenkins 构建日志、Docker 容器镜像和版本接口，
确认正式运行的应用版本。

## 10. 自动回滚机制

部署前读取当前容器使用的镜像，并保存上一版本记录。

使用以下状态文件：

```text
.deploy/current_image
.deploy/previous_image
```

部署脚本通过 Bash ERR Trap 实现错误处理。

```text
部署新版本
    |
    v
HTTP 健康检查及版本验证
    |
    +---- 成功：更新当前版本记录
    |
    +---- 失败：收集诊断信息
                  |
                  v
             读取上一镜像
                  |
                  v
             重新部署旧版本
                  |
                  v
             验证服务恢复
```

回滚需要满足以下条件：

- 存在可信的上一版本记录。
- 上一版本镜像仍保存在本地。
- Docker Engine 正常运行。
- Compose 运行配置仍然有效。

即使旧版本恢复成功，本次新版本发布仍然标记为失败，
避免将故障恢复误判为新版本发布成功。

## 11. 故障实验

项目设计了以下故障验证场景：

| 故障场景 | 预期发现阶段 |
|---|---|
| version.json 格式错误 | Validate |
| Dockerfile 指令拼写错误 | Build Image |
| COPY 引用不存在文件 | Build Image |
| Nginx 健康路径错误 | Test Image |
| 正式部署版本验证失败 | Deploy |

CI 阶段故障重点验证错误版本能否被提前拦截。

CD 阶段故障重点验证故障现场收集和自动回滚机制。

具体实验过程及实际结果见故障排查文档。

## 12. 项目局限与后续优化

### 当前局限

- 使用单节点部署架构。
- Docker 镜像仅保存在本地。
- 仅记录一个上一版本镜像。
- 部署状态依赖 Jenkins Workspace。
- 容器重新创建期间可能出现短暂服务中断。
- 尚未实现数据库迁移及回滚。
- 尚未实现监控告警和发布观察期。
- 未实现独立 Verify 阶段失败后的自动回滚。

### 后续优化方向

- 引入 Harbor 镜像仓库。
- 使用独立 Jenkins Agent 执行构建。
- 使用 Ansible 实现远程服务器自动部署。
- 引入 Prometheus 和 Grafana 进行监控。
- 增加企业微信或钉钉发布通知。
- 实现蓝绿发布或滚动更新。
- 使用 Kubernetes 实现多节点容器编排。

## 13. 相关文档

- [项目架构说明](docs/architecture.md)
- [部署操作指南](docs/deployment.md)
- [版本回滚指南](docs/rollback.md)
- [故障排查记录](docs/troubleshooting.md)
