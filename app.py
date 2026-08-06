#!/usr/bin/env python3
"""
故意包含已知安全漏洞的演示代码
用于验证第16天安全负典自动沉淀流水线
"""

import pickle
import os
import subprocess
import sqlite3
from flask import Flask, request

app = Flask(__name__)

# 漏洞1: 命令注入 (CWE-78)
@app.route('/ping')
def ping():
    host = request.args.get('host', '127.0.0.1')
    # 危险: 未过滤用户输入直接拼接命令
    result = os.popen(f"ping -c 1 {host}").read()
    return result

# 漏洞2: SQL 注入 (CWE-89)
@app.route('/user')
def get_user():
    user_id = request.args.get('id', '1')
    conn = sqlite3.connect('users.db')
    cursor = conn.cursor()
    # 危险: 字符串拼接 SQL
    cursor.execute(f"SELECT * FROM users WHERE id = {user_id}")
    user = cursor.fetchone()
    return str(user)

# 漏洞3: 不安全的反序列化 (CWE-502)
@app.route('/load')
def load_data():
    data = request.args.get('data', '')
    # 危险: 反序列化不可信数据
    obj = pickle.loads(data.encode())
    return str(obj)

# 漏洞4: 硬编码凭据 (CWE-798)
DB_PASSWORD = "SuperSecret123!"
API_KEY = "sk-live-abcdef1234567890"

# 漏洞5: 路径遍历 (CWE-22)
@app.route('/file')
def read_file():
    filename = request.args.get('name', 'readme.txt')
    # 危险: 未过滤路径
    with open(f"/app/files/{filename}", 'r') as f:
        return f.read()

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
