#!/usr/bin/env python3
import json
import os

all_json_outputs: list[str] = os.listdir("slither_results")

# check directory exists
if not os.path.exists("analysis_tables"):
    os.makedirs("analysis_tables")

for file_name in all_json_outputs:
    with open(f"slither_results/{file_name}") as f:
        data = json.load(f)

    rows = []
    # Check if detectors exist
    if "detectors" not in data["results"]:
        print(f"No vulnerabilities found in {file_name}.")
        with open(f"analysis_tables/{file_name.replace('.json', '.md')}", "w") as out:
            out.write("No vulnerabilities found.\n")
        continue

    for vuln in data["results"]["detectors"]:
        name = vuln["check"]
        desc = vuln["description"]
        severity = vuln["impact"]
        fix = vuln.get("recommendation", "N/A")
        rows.append((name, desc, severity, fix))

    with open(f"analysis_tables/{file_name.replace('.json', '.md')}", "w") as out:
        
    # 表头
        out.write("| Vulnerability (check) | Description | Severity (impact) | Confidence | File | Line | Function |\n")
        out.write("|------------------------|-------------|-------------------|------------|------|------|----------|\n")

        for vuln in data["results"]["detectors"]:
            check = vuln.get("check", "")
            desc = vuln.get("description", "").replace("\n", " ")
            impact = vuln.get("impact", "")
            conf = vuln.get("confidence", "")

            # 提取位置
            file = ""
            lines = ""
            func = ""
            if vuln["elements"]:
                elem = vuln["elements"][0]
                file = elem["source_mapping"].get("filename_short", "")
                lines = ",".join(str(l) for l in elem["source_mapping"].get("lines", []))
                # 有些元素可能没有函数父节点，所以要安全获取
                parent = elem.get("type_specific_fields", {}).get("parent", {})
                func = parent.get("name", "")

            out.write(f"| {check} | {desc} | {impact} | {conf} | {file} | {lines} | {func} |\n")

    print(f"Table saved at analysis_tables/{file_name.replace('.json', '.md')}")
    