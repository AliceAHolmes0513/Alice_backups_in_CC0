# Bash 常用速查（#1 学 · 11-30）

> 来源：Greg's Wiki [BashPitfalls](https://mywiki.wooledge.org/BashPitfalls) + stackoverflow 经典 + [Pure Bash Bible](https://github.com/dylanaraps/pure-bash-bible)。
> 环境：GNU bash 5.3.15（PortableGit）。目的：处理临床数据文件（解压/改名/编码/批量）。

## 一、脚本开头三件套

```bash
#!/usr/bin/env bash
set -euo pipefail
```

- `-e` errexit：命令失败即退出（坑：`if cmd`、`cmd ||` 里不生效）
- `-u` nounset：用未定义变量直接报错
- `-o pipefail`：管道任一环失败，整条算失败
- 允许失败的地方：`cmd || true` 或 `cmd ||:`

## 二、引号铁律（第一大坑）

**变量展开永远加双引号**，否则 word splitting（按 IFS 拆）+ globbing（`* ? [` 展开）：

```bash
cp -- "$file" "$target"        # 不是 cp $file $target
[ "$foo" = bar ]               # 不是 [ $foo = bar ]（foo 空时语法错）
cd -P -- "$(dirname -- "$f")"  # 命令替换也引号
```

- 单引号 = 字面（不展开 `$`）；双引号 = 展开变量但禁止拆分/globbing
- `[[ ]]` 里左侧变量不用引号（不拆分），**右侧要引号**（否则当 glob 模式）
- `printf '%s\n' "$foo"`，别 `echo $foo` / `printf "$foo"`（echo 有 `-n`/`\`/通配坑，printf 裸变量是格式串漏洞）

## 三、处理文件（别解析 ls/find 输出）

错误（空格/换行/glob 全炸）：`for f in $(ls *.mp3)`、`for f in $(find . -type f)`、`files=($(find ...))`

正确：

```bash
# 非递归：glob
for file in ./*.mp3; do
    [ -e "$file" ] || continue
    some cmd "$file"
done

# 递归：find -print0 + read -d ''
while IFS= read -r -d '' file; do
    some cmd "$file"
done < <(find . -type f -name '*.mp3' -print0)
```

- 前导 `-` 的文件名：命令前插 `--`，或路径加 `./` 前缀

## 四、文本处理坑

- `cat file | sed 's/x/y/' > file` **会清空文件**（先重定向后读）→ `sed -i` 或写临时文件
- `tr [A-Z] [a-z]` 错 → `LC_COLLATE=C tr A-Z a-z` 或 `tr '[:upper:]' '[:lower:]'`
- `ps aux | grep xxx` 会匹配到自己 → `pgrep xxx`
- 读文件一行：`while IFS= read -r line; do ...; done < file`（`-r` 防反斜杠转义）

## 五、编码（今天 zip 乱码的坑）

- 中文文件名乱码根：zip 里 UTF-8 文件名**本身是对的**，是 PowerShell/.NET 用 GBK(936) 误读（不是 zip 的问题）
- 修复：`iconv -f GBK -t UTF-8 file`；PowerShell `[Text.Encoding]::GetEncoding(936).GetBytes()`
- Unix 文本**不带 BOM**（BOM 干扰 shebang/脚本解析）
- `LC_ALL=C` 强制字节级处理（避免 locale 把 `z` 排中间）
- **zip 中文名解压：用 bash `unzip` 默认就正确**（UTF-8 名），别用 PowerShell `Expand-Archive`/.NET（GBK 误读 → 乱码 + 「Illegal characters in path」）。本机 unzip 6.00 不支持 `-O`，但默认就对（亲测 11-30）

## 六、变量 / 循环 / 算术

- `for i in {1..$n}` 错（花括号先于变量展开）→ `for ((i=1; i<=n; i++))`
- 数字比较 `((foo > 7))`，不是 `[[ $foo > 7 ]]`（`[[` 里 `>` 是字符串比较，`[` 里是重定向）
- `local var=$(cmd)` 掩蔽退出码 → 分开 `local var; var=$(cmd); rc=$?`
- 管道里 `while` 在 subshell，变量不传出来 → 用 process substitution `< <(...)` 或 `shopt -s lastpipe`

## 七、我踩过 / 要防的

1. **zip 中文名乱码**（编码，不是语法）
2. **重命名同名覆盖**（file_0/file_1 同名 → 后盖前）→ 重命名前先查重名
3. **文件名非法字符**（`<>:"/\|?*`）→ 清理再命名
4. **空格文件名**（BashPitfalls 头号坑，今天没踩但必须防）
