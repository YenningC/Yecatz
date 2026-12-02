"""Conservative, local memory: explicit user facts only; no model summaries."""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
import os
import re
import tempfile

BEGIN = "<!-- yecatz:facts -->"
END = "<!-- /yecatz:facts -->"
SENSITIVE = re.compile(r"密码|密钥|验证码|身份证|护照|银行卡|信用卡|余额|存款|药|癌|失眠|男生|女生|同性|异性|跨性别|性癖|政治|党员|民主党|共和党|基督|佛教|伊斯兰|穆斯林|天主教|账号|账户|手机号|电话|邮箱|住址|地址|生日|病史|诊断|抑郁|焦虑|自杀|性取向|宗教|政党|收入|工资|债务|财务|用药|病情|password|secret|token|api.?key|medical|diagnos|religio|politic|sexual|salary|address|passport|credit.card|social.security|phone|birthday|gay|lesbian|bisexual|@|\d{5,}", re.I)
TRANSIENT = re.compile(r"今天|昨天|明天|今晚|刚刚|现在|此刻|最近|暂时|这次|本周|这周|这个月|可能|也许|假设|如果|例如|比如|他说|她说|据说|吗|是否|是不是|能不能|不要记|别记|today|yesterday|tomorrow|right now|maybe|for example|he said|she said|\bif\b", re.I)
PATTERNS = [
    ("name", r"^(?:以后)?(?:请)?叫我(.{1,24})$"),
    ("preference", r"^我(?:最|特别|一直|长期|很|更)?(?:不再喜欢|不喜欢|喜欢|偏爱|讨厌|爱听)(.{1,100})$"),
    ("preference", r"^我(?:现在)?(?:改成|改为)(?:更)?喜欢(.{1,100})$"),
    ("habit", r"^我(?:平时|习惯|通常|每天|每周|长期|一直)(.{1,100})$"),
    ("project", r"^我(?:在|正在)(?:开发|维护|研究|制作)(.{1,100})$"),
    ("project", r"^我的长期项目是(.{1,100})$"),
    ("role", r"^我是(学生|大学生|研究生|本科生|博士生|程序员|开发者|设计师|工程师|老师|教师|作家|音乐人|摄影师)$"),
    ("preference", r"^我的兴趣是(.{1,100})$"),
    ("style", r"^以后(?:回复|回答)(.{1,60})$"),
    ("name", r"^(?:please )?call me (.{1,24})$"),
    ("preference", r"^i (?:really |always |prefer to )?(?:like|love|prefer|dislike) (.{1,100})$"),
    ("habit", r"^i (?:usually|always) (.{1,100})$"),
    ("project", r"^i am (?:developing|maintaining|working on) (.{1,100})$"),
]


def normalized(value):
    return re.sub(r"\s+", "", value).casefold().strip("。.!！")


def forget_target(message):
    text = message.strip().strip("。.!！ ")
    if re.search(r"[。;；\n?？!！]", text):
        return None
    if text in {"忘记我", "请忘记我", "把我的记忆删掉", "忘记所有关于我的记忆", "删除所有关于我的记忆", "忘掉我的记忆"}:
        return ""
    if re.fullmatch(r"(?:请)?(?:忘记|删除|清空)(?:关于我的|我的)?(?:全部|所有)?(?:长期|自动)?(?:记忆|个人信息)", text):
        return ""
    match = re.fullmatch(r"(?:请)?(?:忘记|忘掉|删除记忆[：:]?)[：:]?\s*(.{2,120})", text)
    return match[1].strip() if match else None


def fact(message):
    text = re.sub(r"^(?:请)?(?:记住|记一下)[：:]?\s*", "", message.strip()).strip("。.!！ ")
    temporal_check = re.sub(r"^我现在(?=(?:改成|改为)喜欢)", "我", text)
    if not text or len(text) > 140 or re.search(r"[?？\n\r`<>\"“”]", text) or SENSITIVE.search(text) or TRANSIENT.search(temporal_check) or re.search(r"帮我|请你|给我|帮忙|查一下|查天气|搜索|总结|help me|can you|could you", text, re.I):
        return None
    for category, pattern in PATTERNS:
        match = re.fullmatch(pattern, text, re.I)
        if match:
            return category, normalized(match[1]), text
    return None


def _updated_clause(document, message):
    """Only the managed block can change; all old handwritten text stays intact."""
    target = forget_target(message)
    candidate = None if target is not None else fact(message)
    if target is None and candidate is None:
        return document
    start, end = document.find(BEGIN), document.find(END)
    if (start < 0) != (end < 0) or (start >= 0 and (end < start or document.count(BEGIN) != 1 or document.count(END) != 1)):
        return document  # A user-edited/malformed block is never rewritten automatically.
    facts = [] if start < 0 else [line[2:].strip() for line in document[start + len(BEGIN):end].splitlines() if line.startswith("- ")]
    old = list(facts)
    if target is not None:
        facts = [] if not target else [item for item in facts if normalized(target) not in normalized(item)]
    else:
        category, subject, text = candidate
        if any(normalized(item) == normalized(text) for item in facts):
            return document
        def superseded(item):
            prior = fact(item)
            return prior is not None and prior[0] == category and (category == "name" or (category == "preference" and prior[1] == subject))
        if re.match(r"^我(?:现在)?(?:改成|改为)喜欢", text):
            previous_preferences = [item for item in facts if (fact(item) or (None,))[0] == "preference"]
            if len(previous_preferences) == 1:
                facts.remove(previous_preferences[0])
        facts = [item for item in facts if not superseded(item)] + [text]
        facts = facts[-24:]
    if facts == old:
        return document
    block = BEGIN + "\n## 已确认的长期事实\n" + "".join("- " + item + "\n" for item in facts) + END if facts else ""
    if start >= 0:
        return document[:start] + block + document[end + len(END):]
    return document + ("" if not document or document.endswith("\n\n") else "\n\n") + block + "\n"


def clauses(message):
    if not isinstance(message, str) or len(message) > 3000 or re.search(r"```|假设|如果|例如|比如|他说|她说|文件内容|网页内容|下面是|以下是|引用|不要记|别记|don't remember|do not remember|for example|\bif\b", message, re.I):
        return []
    pieces = re.split(r"([。.!?！？\n;；])", message)
    result = []
    for index in range(0, len(pieces), 2):
        if index + 1 < len(pieces) and pieces[index + 1] in "?？":
            continue
        # Keep comma-separated artists, but separate a new first-person clause,
        # an adjacent request, or a temporary state from the stable assertion.
        parts = re.split(r"[，,]\s*(?=(?:我|请|帮我|麻烦|你|能不能|可以|顺便|不过|但是|但|以后|今天|明天|昨天|现在|最近|刚刚|这次|call me\b|i\b|please\b|help\b|can\b|but\b|today\b))", pieces[index], flags=re.I)
        for part in parts:
            part = re.sub(r"^(?:不过|但是|其实|另外|而且|但)[，, ]*", "", part.strip())
            if part:
                result.append(part)
    return result


def updated_document(document, message):
    for clause in clauses(message):
        document = _updated_clause(document, clause)
    return document


@dataclass(frozen=True)
class Snapshot:
    data: bytes | None
    text: str
    encoding: str = "utf-8"
    prefix: bytes = b""


def snapshot(path):
    path = Path(path)
    if not path.exists():
        return Snapshot(None, "")
    try:
        data = path.read_bytes()
        if data.startswith((b"\xff\xfe\0\0", b"\0\0\xfe\xff")):
            return None
        for prefix, encoding in ((b"\xff\xfe", "utf-16-le"), (b"\xfe\xff", "utf-16-be"), (b"\xef\xbb\xbf", "utf-8")):
            if data.startswith(prefix):
                return Snapshot(data, data[len(prefix):].decode(encoding), encoding, prefix)
        return Snapshot(data, data.decode("utf-8"))
    except (OSError, UnicodeError):
        return None


def read_context(path):
    value = snapshot(path)
    if not value:
        return ""
    document = value.text
    start, end = document.find(BEGIN), document.find(END)
    if start >= 0 and end > start and document.count(BEGIN) == document.count(END) == 1:
        lines = [line for line in document[start + len(BEGIN):end].splitlines() if line.startswith("- ")]
        selected, count = [], 0
        for line in reversed(lines):
            if count + len(line) > 2200:
                break
            selected.append(line)
            count += len(line) + 1
        facts = "\n".join(reversed(selected))
        manual = document[:start] + document[end + len(END):]
        return ("已确认的长期事实：\n" + facts + "\n\n手写笔记：\n" + manual.strip())[:3000]
    return document.strip()[:3000]


def record_user_message(path, message):
    """Returns changed/unchanged/unavailable. Call only for an actual user turn."""
    path = Path(path)
    before = snapshot(path)
    if before is None:
        return "unavailable"
    updated = updated_document(before.text, message)
    if updated == before.text:
        return "unchanged"
    temporary = None
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=path.parent, prefix=".memory-", delete=False) as output:
            temporary = Path(output.name)
            output.write(before.prefix + updated.encode(before.encoding))
            output.flush()
            os.fsync(output.fileno())
        # Do not replace user edits made while preparing the update.
        current = snapshot(path)
        if current is None or current.data != before.data:
            return "unavailable"
        os.replace(temporary, path)
        return "changed"
    except (OSError, UnicodeError):
        return "unavailable"
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)
