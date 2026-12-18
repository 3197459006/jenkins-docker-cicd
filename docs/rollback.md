# 版本回滚操作手册

## 1. 回滚目的

当新版本部署后无法正常提供服务，或者发布验证失败时，
使用上一版本镜像恢复Web服务。

## 2. 回滚适用场景

- 新版本无法正常启动。
- HTTP健康检查失败。
- 应用版本验证失败。
- 新版本出现严重功能异常。
- 发布后发现需要紧急恢复旧版本。

## 3. 回滚前提

- 已经存在经过验证的旧版本。
- 旧版本镜像仍然存在。
- Docker Engine正常运行。
- Compose配置可以正常使用。
- 当前没有其他部署任务正在执行。

## 4. 回滚状态文件

### current_image

记录最近验证成功的镜像版本。

```text
.deploy/current_image
```

### previous_image

记录本次部署前的镜像版本。

```text
.deploy/previous_image
```

注意状态文件位于执行部署脚本的工作目录中。

Jenkins部署与人工部署使用不同的工作目录，
不能混用两者的状态文件。

## 5. 自动回滚流程

```text
正式部署新版本
    ↓
执行部署后烟雾测试
    ↓
验证失败
    ↓
触发ERR错误处理函数
    ↓
收集诊断信息
    ↓
读取previous_image
    ↓
检查旧镜像
    ↓
使用Compose重新部署旧镜像
    ↓
执行烟雾测试
    ↓
更新current_image
```

即使回滚成功，原始发布任务仍然返回失败状态。

## 6. 手动回滚

以下操作仅适用于人工部署目录中存在可信状态记录的情况。

### 6.1 查看当前镜像

```bash
docker inspect ops-web \
  --format '{{.Config.Image}}'
```

### 6.2 查看上一版本

```bash
cat .deploy/previous_image
```

### 6.3 检查旧镜像

```bash
PREVIOUS_IMAGE="$(cat .deploy/previous_image)"

docker image inspect "$PREVIOUS_IMAGE" \
  --format '{{.Id}}'
```

### 6.4 保存当前现场

```bash
./scripts/collect-diagnostics.sh
```

### 6.5 执行回滚

```bash
./scripts/rollback.sh
```

### 6.6 查看执行结果

```bash
echo $?
```

退出码0表示脚本执行成功。

## 7. Jenkins部署后的人工恢复

Jenkins工作空间通常位于：

/var/lib/jenkins/workspace/ops-web-cicd

应以实际任务的Workspace路径为准。

首先确认没有构建正在执行，
并确认工作空间属于可信的项目版本。

检查上一版本记录：

```bash
sudo -u jenkins cat \
  /var/lib/jenkins/workspace/ops-web-cicd/.deploy/previous_image
```

确认回滚目标正确后，以Jenkins用户执行对应回滚脚本：

```bash
sudo -u jenkins \
  /var/lib/jenkins/workspace/ops-web-cicd/scripts/rollback.sh
```

## 8. 回滚结果验证

### 容器版本

```bash
docker inspect ops-web \
  --format '{{.Config.Image}}'
```

### 容器健康状态

```bash
docker inspect ops-web \
  --format '{{.State.Health.Status}}'
```

### HTTP健康接口

```bash
curl -i http://127.0.0.1:8135/health
```

### HTTP版本接口

```bash
curl -fsS http://127.0.0.1:8135/version.json
```

回滚成功需要满足：

- 容器使用预期旧镜像。
- 容器状态为running。
- 健康状态为healthy。
- HTTP健康接口返回200及ok。
- 版本接口与旧版本一致。

## 9. 回滚失败处理

回滚失败时，检查以下内容：

- 上一版本镜像是否存在。
- Docker服务是否可用。
- Compose配置是否被错误修改。
- 宿主机端口是否被占用。
- 旧版本是否能够正常启动。
- 磁盘空间和内存是否充足。

不要连续盲目执行回滚命令。

保存故障信息后，根据实际原因处理。

## 10. 当前回滚方案的局限

- 仅支持上一镜像版本回滚。
- 不能自动恢复已修改的Compose配置。
- 不能自动恢复数据库结构及数据。
- 依赖本地镜像和状态文件。
- 无法保证回滚期间服务不中断。
- Jenkins独立Verify阶段失败不会自动触发当前部署脚本的回滚。
