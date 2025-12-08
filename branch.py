#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
功能：根据当前目录下的一级子目录创建对应git分支，每个分支仅保留对应目录内容并推送到远程
修复：完整覆盖git分支非法字符，确保所有特殊字符都能被清理
注意事项：
1. 仅在git仓库根目录运行
2. 会删除同名本地/远程分支（请确保老分支内容已备份）
3. 会清理每个分支中除目标目录外的所有文件/目录
4. 运行前确保仓库无未提交修改
"""

import os
import shutil
import subprocess
import sys
import re
import time

def run_git_cmd(cmd, check=True):
    """执行git命令，返回执行结果（状态码、 stdout、 stderr）"""
    try:
        result = subprocess.run(
            cmd,
            shell=False,
            text=True,
            capture_output=True,
            check=check
        )
        return result.returncode, result.stdout.strip(), result.stderr.strip()
    except subprocess.CalledProcessError as e:
        return e.returncode, e.stdout.strip(), e.stderr.strip()

def is_git_repo():
    """检查当前目录是否为git仓库"""
    ret_code, _, _ = run_git_cmd(["git", "rev-parse", "--is-inside-work-tree"], check=False)
    return ret_code == 0

def has_uncommitted_changes():
    """检查仓库是否有未提交的修改"""
    ret_code, stdout, _ = run_git_cmd(["git", "status", "--porcelain"], check=False)
    return len(stdout) > 0

def get_current_branch():
    """获取当前所在分支名称"""
    ret_code, stdout, stderr = run_git_cmd(["git", "rev-parse", "--abbrev-ref", "HEAD"])
    if ret_code != 0:
        raise RuntimeError(f"获取当前分支失败：{stderr}")
    return stdout

def get_target_directories():
    """获取当前目录下的一级子目录（排除隐藏目录和.git目录）"""
    target_dirs = []
    for entry in os.listdir():
        # 只保留非隐藏的一级目录（排除.git和以.开头的隐藏目录）
        if (os.path.isdir(entry) and 
            not entry.startswith('.') and 
            entry != ".git"):
            target_dirs.append(entry)
    return target_dirs

def clean_branch_name(dir_name):
    """清理目录名称，生成合法的git分支名（完整覆盖所有非法字符）"""
    # Git分支名完整禁止规则（参考官方文档）：
    # 1. 不能包含 ASCII 控制字符（0-31、127）
    # 2. 不能包含以下字符：~ ^ : ? * [ \ # " ' ; < > | & ! $ ( ) { } , . /
    # 3. 不能包含空格、制表符、换行符等空白字符
    # 4. 不能以 / 开头或结尾，不能有连续的 /
    # 5. 不能是 . 或 ..
    # 6. 不能以 - 开头或结尾
    # 7. 不能包含 @{ （特殊引用语法）
    # 8. 不能超过 255 个字符

    # 1. 移除ASCII控制字符
    branch_name = re.sub(r'[\x00-\x1F\x7F]', '', dir_name)
    
    # 2. 替换所有非法可见字符为下划线（包含[]等之前遗漏的字符）
    illegal_chars = r'[~^:?*\\#"\';<>|&!$(){}.,/[\]@{} ]'
    branch_name = re.sub(illegal_chars, '_', branch_name)
    
    # 3. 处理斜杠：替换为下划线（避免路径分隔符问题）
    branch_name = re.sub(r'/', '_', branch_name)
    
    # 4. 替换连续的下划线（避免多个非法字符导致的连续下划线）
    branch_name = re.sub(r'_+', '_', branch_name)
    
    # 5. 移除开头和结尾的下划线、连字符
    branch_name = branch_name.strip('_-')
    
    # 6. 处理特殊情况：如果清理后为空，使用哈希值生成默认名
    if not branch_name:
        branch_name = f"dir_{hash(dir_name)[:8]}"
    
    # 7. 处理以数字开头的情况（可选，增强可读性）
    if branch_name and branch_name[0].isdigit():
        branch_name = f"dir_{branch_name}"
    
    # 8. 限制长度（git分支名最大255字符）
    if len(branch_name) > 255:
        branch_name = branch_name[:250] + f"_{hash(branch_name)[-4:]}"  # 保留前250字符+哈希后缀
    
    # 9. 最后再清理一次可能产生的首尾下划线（避免步骤6后又出现）
    branch_name = branch_name.strip('_-')
    
    # 10. 再次检查空值（极端情况）
    if not branch_name:
        branch_name = f"dir_{hash(dir_name)[:8]}"
    
    return branch_name

def clean_branch_content(target_dir):
    """清理当前分支内容，仅保留目标目录和.git目录"""
    for entry in os.listdir():
        # 跳过.git目录和目标目录
        if entry == ".git" or entry == target_dir:
            continue
        
        # 删除文件/链接或目录
        entry_path = os.path.abspath(entry)
        try:
            if os.path.isfile(entry_path) or os.path.islink(entry_path):
                os.remove(entry_path)
                print(f"✅ 删除文件：{entry}")
            elif os.path.isdir(entry_path):
                shutil.rmtree(entry_path)
                print(f"✅ 删除目录：{entry}")
        except Exception as e:
            raise RuntimeError(f"删除 {entry} 失败：{str(e)}")

def create_and_push_branch(dir_name):
    """创建分支、清理内容、提交并推送到远程（完整处理所有非法字符）"""
    print(f"\n==================================================")
    print(f"📌 开始处理目录：{dir_name}")
    
    # 清理生成合法的分支名
    branch_name = clean_branch_name(dir_name)
    if branch_name != dir_name:
        print(f"ℹ️  目录名称包含非法字符，自动转换为合法分支名：{branch_name}")
    
    # 1. 删除本地同名分支（如果存在）
    ret_code, _, _ = run_git_cmd(["git", "show-ref", "--verify", "--quiet", f"refs/heads/{branch_name}"], check=False)
    if ret_code == 0:
        print(f"⚠️  本地分支 {branch_name} 已存在，正在删除...")
        ret_code, _, stderr = run_git_cmd(["git", "branch", "-D", branch_name])
        if ret_code != 0:
            raise RuntimeError(f"删除本地分支 {branch_name} 失败：{stderr}")
        print(f"✅ 本地分支 {branch_name} 已删除")
    
    # 2. 删除远程同名分支（如果存在）
    ret_code, _, _ = run_git_cmd(["git", "ls-remote", "--exit-code", "--heads", "origin", branch_name], check=False)
    if ret_code == 0:
        print(f"⚠️  远程分支 origin/{branch_name} 已存在，正在删除...")
        ret_code, _, stderr = run_git_cmd(["git", "push", "origin", "--delete", branch_name])
        if ret_code != 0:
            raise RuntimeError(f"删除远程分支 {branch_name} 失败：{stderr}")
        print(f"✅ 远程分支 origin/{branch_name} 已删除")
    
    # 3. 创建并切换到新分支
    print(f"📥 创建并切换到分支 {branch_name}...")
    ret_code, _, stderr = run_git_cmd(["git", "checkout", "-b", branch_name])
    if ret_code != 0:
        raise RuntimeError(f"创建分支 {branch_name} 失败：{stderr}")
    
    # 4. 清理分支内容（仅保留目标目录）
    try:
        clean_branch_content(dir_name)
    except Exception as e:
        # 清理失败时切换回原分支
        raise RuntimeError(f"清理分支内容失败：{str(e)}")
    
    # 5. 提交更改
    print(f"📝 提交分支 {branch_name} 更改...")
    ret_code, _, _ = run_git_cmd(["git", "add", "."])
    # 检查是否有需要提交的内容
    ret_code, stdout, _ = run_git_cmd(["git", "status", "--porcelain"], check=False)
    if len(stdout) == 0:
        print(f"ℹ️  分支 {branch_name} 无更改需要提交")
    else:
        commit_msg = f"Init branch for directory: {dir_name} (branch: {branch_name})"
        # 提交信息长度限制（git默认限制50字符标题，这里截断处理）
        if len(commit_msg) > 50:
            commit_msg = commit_msg[:47] + "..."
        ret_code, _, stderr = run_git_cmd(["git", "commit", "-m", commit_msg])
        if ret_code != 0:
            raise RuntimeError(f"提交分支 {branch_name} 失败：{stderr}")
        print(f"✅ 分支 {branch_name} 提交成功")
    
    # 6. 推送到远程仓库
   # 6. 推送到远程仓库（添加重试逻辑）
    max_retries = 3
    retry_count = 0
    while retry_count < max_retries:
        print(f"🚀 推送分支 {branch_name} 到远程（尝试 {retry_count+1}/{max_retries}）...")
        ret_code, _, stderr = run_git_cmd(["git", "push", "--set-upstream", "origin", branch_name])
        if ret_code == 0:
            print(f"✅ 分支 {branch_name} 推送成功")
            break
        retry_count += 1
        print(f"⚠️ 推送失败，正在重试（{retry_count}/{max_retries}）... 错误：{stderr}")
        time.sleep(2)  # 等待2秒后重试
    if ret_code != 0:
        raise RuntimeError(f"推送分支 {branch_name} 失败：{stderr}")
    
    return dir_name, branch_name  # 返回原始目录名和分支名的映射

def main():
    # 前置检查
    if not is_git_repo():
        print("❌ 错误：当前目录不是git仓库，请在git仓库根目录运行脚本")
        sys.exit(1)
    
    if has_uncommitted_changes():
        print("❌ 错误：仓库存在未提交的修改，请先提交或 stash 后再运行")
        sys.exit(1)
    
    # 获取目标目录和当前分支
    target_dirs = get_target_directories()
    if not target_dirs:
        print("❌ 错误：当前目录下没有找到符合条件的一级子目录（排除隐藏目录）")
        sys.exit(1)
    
    current_branch = get_current_branch()
    print(f"ℹ️ 当前分支：{current_branch}")
    print(f"ℹ️ 找到 {len(target_dirs)} 个目标目录：{target_dirs}")
    
    # 记录目录名和分支名的映射关系
    dir_branch_map = []
    
    try:
        # 处理所有分支
        for dir_name in target_dirs:
            dir_branch = create_and_push_branch(dir_name)
            dir_branch_map.append(dir_branch)
        
        # 切换回原分支
        print(f"\n==================================================")
        print(f"📌 切换回原分支 {current_branch}...")
        ret_code, _, stderr = run_git_cmd(["git", "checkout", current_branch])
        if ret_code != 0:
            raise RuntimeError(f"切换回原分支 {current_branch} 失败：{stderr}")
        
        # 输出目录名和分支名的映射关系
        print(f"\n🎉 所有分支处理完成！")
        print(f"\n📋 目录名 → 分支名 映射关系：")
        for dir_name, branch_name in dir_branch_map:
            if dir_name == branch_name:
                print(f"  • {dir_name} → {branch_name}")
            else:
                print(f"  • {dir_name} → {branch_name} （已自动清理非法字符）")
        
    except Exception as e:
        # 出错时切换回原分支
        print(f"\n❌ 处理过程中出错：{str(e)}")
        print(f"🔄 正在切换回原分支 {current_branch}...")
        run_git_cmd(["git", "checkout", current_branch], check=False)
        sys.exit(1)

if __name__ == "__main__":
    main()