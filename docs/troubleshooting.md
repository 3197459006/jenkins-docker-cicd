# 故障排查与复盘记录

## 1. 故障实验汇总

| 编号 | 故障名称 | 预期失败阶段 |
|---|---|---|
| 01 | JSON格式错误 | Validate |
| 02 | Dockerfile指令错误 | Build Image |
| 03 | COPY源文件缺失 | Build Image |
| 04 | 健康检查路径错误 | Test Image |
| 05 | 正式部署版本验证失败 | Deploy |

---

## 2. 故障一：JSON格式错误

### 故障现象

Jenkins流水线在Validate阶段失败。

### 典型错误日志

```text
[ERROR] web/version.json is not valid JSON
Expecting ',' delimiter
```

### 中文解释

version.json不是合法的JSON文件，字段之间缺少逗号。

### 排查过程

```bash
cat -n web/version.json

python3 -m json.tool web/version.json

./scripts/validate.sh
```

### 根本原因

JSON字段之间缺少必要的分隔符。

### 修复方法

恢复正确的JSON格式，并重新提交代码。

### 修复后验证

```bash
python3 -m json.tool web/version.json

./scripts/validate.sh
```

### 预防措施

在镜像构建前自动检查JSON文件是否合法。

### 实际实验记录

- Jenkins构建编号：待填写
- 正式服务影响：待填写
- 修复构建结果：待填写

---

## 3. 故障二：Dockerfile指令错误

### 故障现象

项目校验通过，但Docker镜像构建失败。

### 典型错误日志

```text
unknown instruction: FROOM
```

### 中文解释

Docker无法识别FROOM指令。

### 排查过程

```bash
cat -n Dockerfile

head -n 5 Dockerfile
```

### 根本原因

Dockerfile中的FROM指令拼写错误。

### 修复方法

将FROOM恢复为FROM。

### 修复后验证

```bash
docker build -t ops-web:build-check .
```

### 预防措施

增加Dockerfile静态检查，
并保留流水线镜像构建阶段。

### 实际实验记录

- Jenkins构建编号：待填写
- 正式服务影响：待填写
- 修复构建结果：待填写

---

## 4. 故障三：COPY源文件缺失

### 故障现象

Docker镜像构建过程中无法复制Nginx配置文件。

### 典型错误日志

```text
failed to calculate checksum
nginx/missing.conf: not found
```

### 中文解释

Docker构建上下文中不存在指定的源文件。

### 排查过程

```bash
pwd

ls -l nginx/

cat -n Dockerfile

cat -n .dockerignore
```

### 根本原因

Dockerfile中的COPY源路径与实际文件路径不一致。

### 修复方法

恢复正确路径：

```dockerfile
COPY nginx/default.conf /etc/nginx/conf.d/default.conf
```

### 预防措施

- 构建前检查必要文件。
- 检查COPY源路径。
- 检查.dockerignore排除规则。

### 实际实验记录

- Jenkins构建编号：待填写
- 正式服务影响：待填写
- 修复构建结果：待填写

---

## 5. 故障四：健康检查路径错误

### 故障现象

镜像构建成功，容器能够启动，
但是HTTP烟雾测试失败。

### 典型错误日志

```text
curl: (22) The requested URL returned error: 404
[ERROR] Health check failed after 20 attempts
```

### 排查过程

检查测试容器状态：

```bash
docker ps -a
```

测试容器存在时，检查健康接口：

```bash
curl -i http://127.0.0.1:18135/health
```

检查Nginx配置：

```bash
cat -n nginx/default.conf
```

测试容器已经删除时，查看Jenkins归档的：

test-container.log

### 根本原因

Nginx健康检查路径指向不存在的文件。

### 修复方法

恢复正确配置：

```nginx
location = /health {
    default_type text/plain;
    try_files /health =404;
}
```

### 预防措施

构建完成后必须执行临时容器运行测试，
不能仅依赖nginx -t语法检查。

### 实际实验记录

- Jenkins构建编号：待填写
- 正式服务影响：待填写
- 修复构建结果：待填写

---

## 6. 故障五：正式部署版本验证失败

### 实验目的

验证新镜像通过CI测试后，
正式部署验证失败时能否自动恢复上一版本。

### 故障现象

临时容器测试成功，
正式容器已经被替换，
但部署脚本中的版本验证失败。

### 典型错误日志

```text
[ERROR] Expected version was not found
[ERROR] Deployment failed with exit code: 1
[INFO] Starting automatic rollback
[OK] Automatic rollback completed
```

### 排查过程

查看Jenkins控制台日志。

检查正式容器镜像：

```bash
docker inspect ops-web \
  --format '{{.Config.Image}}'
```

检查HTTP版本接口：

```bash
curl -fsS http://127.0.0.1:8135/version.json
```

检查Jenkins归档的诊断目录：

```text
diagnostics/deploy-failed-时间/
diagnostics/jenkins-构建编号/
```

重点分析：

- compose-ps.txt
- compose-logs.txt
- health-curl.txt
- version-curl.txt
- ops-web-inspect.json

### 根本原因

故障实验中人为设置了错误的预期版本，
导致正式服务实际版本与脚本预期不一致。

### 恢复机制

1. 烟雾测试返回非0退出码。
2. deploy.sh触发ERR错误处理函数。
3. 收集回滚前的诊断信息。
4. rollback.sh读取上一镜像记录。
5. Compose重新创建旧版本容器。
6. 执行旧版本烟雾测试。
7. 更新当前镜像记录。
8. Jenkins保留失败构建状态。

### 修复方法

撤销人为引入的错误版本判断，
重新提交并执行流水线。

### 预防措施

- 使用统一的镜像版本生成规则。
- 发布前后检查实际版本。
- 保留经过验证的旧镜像。
- 对自动回滚机制进行定期演练。

### 实际实验记录

- 故障构建编号：待填写
- 故障前镜像：待填写
- 故障新镜像：待填写
- 回滚后镜像：待填写
- 自动回滚结果：待填写
- 故障恢复耗时：待填写
- 修复构建编号：待填写
