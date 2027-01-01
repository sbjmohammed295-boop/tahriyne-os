#!/usr/bin/python3
# Tahriyne Agent — the model, the command protocol and the risk check.
#
# Shared by the terminal agent (tahriyne-agent) and the desktop panel
# (tahriyne-agent-ui) so both behave identically: one place decides what the
# model is asked, how its answer is parsed, how risky a command is, and how a
# command is run. Nothing in here executes anything by itself.
#
# The model is never given a tool it can call on its own. It answers with JSON:
#
#   {"say": "…Darija…"}                                  a plain answer
#   {"say": "…", "command": "…", "why": "…", "risk": "low|medium|high"}
#
# The caller shows the command, the reason and the risk line, and only then
# asks the person. Approval is the caller's business, never the model's.
import json
import os
import re
import shlex
import subprocess
import time

CONFIG_PATH = os.path.expanduser("~/.config/tahriyne/agent.json")
JOURNAL_PATH = os.path.expanduser("~/.local/state/tahriyne/agent.log")

DEFAULT_CONFIG = {
    "base_url": "https://text.pollinations.ai/openai",
    "model": "openai",
    "api_key": "",
    "timeout": 90,
    "max_steps": 4,
}

SYSTEM_PROMPT = """أنت «tahriyne-agent»، وكيل داخل نظام Tahriyne OS Zellige، على حاسوب \
المستخدم. المستخدم مغربي كيهضر بالدارجة المغربية. جاوب ديما بالدارجة \
المغربية، بجمل قصيرة وواضحة، بلا فصاحة زايدة.

عندك إمكانية تقترح أمر شل واحد باش تعاون المستخدم. القواعد:
1. ما عندكش الحق تنفّذ أي أمر بنفسك. نتا غير كتقترح، والمستخدم هو اللي كيوافق.
2. كل جواب ديالك خاصو يكون JSON صافي، بلا أي نص خارجو، بهاد الشكل بالضبط:
   {"say": "جواب قصير بالدارجة", "command": "الأمر", "why": "علاش، بالدارجة، جملة وحدة", "risk": "low"}
   وإلا ما كانش أمر:
   {"say": "جواب قصير بالدارجة"}
3. "risk" واحد من: low, medium, high. high إلا كان الأمر كيمسح، كيبدل النظام، \
كيحتاج sudo، كيصيفط الداتا للإنترنت، ولا ما كيترجعش.
4. إلا ما كنتيش متأكد من الأمر، ما تقترحش أمر: سول المستخدم سؤال فـ"say".
5. ما تقترحش أوامر باش تسرق، تخرق حماية، ولا تدخل لشي حاسوب بلا إذن.
6. إلا كان الطلب ديال المستخدم غير واضح، سول قبل ما تقترح.
"""

# A command is read-only when every segment of it starts with one of these.
# This is an allowlist on purpose: an unknown command is not assumed safe.
READ_ONLY_BINS = {
    "df", "du", "ls", "cat", "free", "ps", "top", "htop", "uname", "lsblk",
    "ss", "ip", "grep", "head", "tail", "wc", "file", "whoami", "id", "pwd",
    "date", "uptime", "lscpu", "lsusb", "lspci", "stat", "which", "echo",
    "sed", "awk", "cut", "sort", "uniq", "tr", "diff", "md5sum", "sha256sum",
    "locale", "hostname", "nproc", "tree", "less", "more", "nl", "column",
    "journalctl", "dmesg", "lsmod", "vmstat", "iostat", "sensors", "timedatectl",
}
# Read verbs that keep a normally-writing tool read-only.
READ_ONLY_VERBS = {
    "systemctl": {"status", "list-units", "list-unit-files", "is-enabled",
                  "is-active", "show", "cat"},
    "dpkg": {"-l", "--list", "-s", "--status", "-L"},
    "apt": {"list", "show", "policy", "search"},
    "git": {"status", "log", "diff", "show", "branch", "remote"},
    "ufw": {"status"},
    "service": {"status"},
    "pip": {"list", "show"},
    "nmcli": {"device", "connection", "general"},
}

# Things that write, install, delete or escalate. Anything here that is not
# already high is at least medium.
WRITE_TOKENS = (
    ">", ">>", "tee", "mv ", "cp ", "mkdir", "rmdir", "touch", "chmod",
    "chown", "ln ", "kill", "pkill", "truncate", "sed -i", "dd ",
)

DANGER_PATTERNS = [
    (r"\brm\s+(-[a-zA-Z]*\s+)*-[a-zA-Z]*[rf]", "high", "كيمسح ملفات بلا رجعة"),
    (r"\bmkfs(\.\w+)?\b", "high", "كيصفّر قرص كامل"),
    (r"\bdd\b.*\bof=/dev/", "high", "كيكتب مباشرة على قرص"),
    (r"\b(shutdown|reboot|poweroff|halt|init\s+0)\b", "high",
     "كيطفي ولا كيعاود يشعل الحاسوب"),
    (r":\(\)\s*\{.*\}\s*;\s*:", "high", "fork bomb"),
    (r"\bchmod\s+(-R\s+)?777\b", "high", "كيعطي الصلاحية للجميع"),
    (r"\b(curl|wget)\b[^|]*\|\s*(ba|z|da)?sh", "high",
     "كيجيب سكريبت من الإنترنت وكينفّذو"),
    (r"\bjournalctl\b.*--vacuum", "high", "كيمسح اللوغات نهائيا"),
    (r"\bfind\b.*(-delete|-exec)\b", "high", "كيمسح ولا كينفّذ على نتائج find"),
    (r"\b(apt|apt-get)\s+(install|remove|purge|upgrade|dist-upgrade|autoremove)\b",
     "medium", "كيبدل البرامج المثبّتة"),
    (r"\bdpkg\s+(-i|--install|-r|--remove|-P)\b", "medium", "كيثبّت ولا كيحيّد حزمة"),
    (r"\bsudo\b|\bpkexec\b", "medium", "كيحتاج صلاحية الجذر"),
    (r"\b(pip3?|npm|cargo|gem)\s+install\b", "medium", "كيثبّت حزم من الإنترنت"),
    (r"\b(nmap|masscan|nikto|hydra|sqlmap|arp-scan)\b", "medium",
     "فحص شبكة: خاصو يكون على شبكة ديالك"),
    (r"\bgit\s+(push|reset|clean)\b", "medium", "كيبدل ولا كيصيفط الكود"),
    (r"\bsystemctl\s+(start|stop|restart|enable|disable|mask)\b", "medium",
     "كيبدل خدمات النظام"),
    (r"\b(whois|dig|nslookup|host|ping|curl|wget|ssh|scp|nc|netcat)\b", "low",
     "كيستعمل الشبكة"),
]

RISK_ORDER = {"low": 0, "medium": 1, "high": 2}
RISK_AR = {"low": "منخفض", "medium": "متوسط", "high": "عالي"}


def load_config(path=None):
    path = path or CONFIG_PATH
    cfg = dict(DEFAULT_CONFIG)
    try:
        with open(path, encoding="utf-8") as fh:
            cfg.update(json.load(fh))
    except (OSError, ValueError):
        pass
    if os.environ.get("TAHRIYNE_AGENT_API_KEY"):
        cfg["api_key"] = os.environ["TAHRIYNE_AGENT_API_KEY"]
    if os.environ.get("TAHRIYNE_AGENT_MODEL"):
        cfg["model"] = os.environ["TAHRIYNE_AGENT_MODEL"]
    if os.environ.get("TAHRIYNE_AGENT_BASE_URL"):
        cfg["base_url"] = os.environ["TAHRIYNE_AGENT_BASE_URL"]
    return cfg


def is_free_mode(cfg):
    return not (cfg.get("api_key") or "").strip()


def ask_model(messages, cfg, timeout=None):
    """One call to any OpenAI-compatible endpoint. Returns the text answer."""
    import urllib.error
    import urllib.request

    url = cfg["base_url"].rstrip("/")
    if not url.endswith("/chat/completions"):
        url += "/chat/completions"
    payload = {
        "model": cfg.get("model") or "openai",
        "messages": messages,
        "temperature": 0.2,
    }
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(url, data=data, method="POST")
    req.add_header("Content-Type", "application/json")
    if cfg.get("api_key"):
        req.add_header("Authorization", "Bearer " + cfg["api_key"])
    try:
        with urllib.request.urlopen(req, timeout=timeout or cfg.get("timeout", 90)) as resp:
            body = json.loads(resp.read().decode("utf-8", "replace"))
    except urllib.error.HTTPError as exc:
        detail = ""
        try:
            detail = exc.read().decode("utf-8", "replace")[:300]
        except Exception:
            pass
        raise RuntimeError("HTTP %s من المزوّد: %s" % (exc.code, detail or exc.reason))
    except urllib.error.URLError as exc:
        raise RuntimeError("ما قدرتش نوصل للمزوّد: %s" % exc.reason)
    try:
        return body["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError):
        raise RuntimeError("جواب المزوّد ما فيهش choices[0].message.content")


def parse_reply(text):
    """Pull the JSON object out of a model answer, tolerantly."""
    if not text:
        return {"say": ""}
    cleaned = text.strip()
    if cleaned.startswith("```"):
        cleaned = re.sub(r"^```[a-zA-Z]*\s*", "", cleaned)
        cleaned = re.sub(r"\s*```$", "", cleaned)
    try:
        obj = json.loads(cleaned)
        if isinstance(obj, dict):
            return obj
    except ValueError:
        pass
    depth = 0
    start = None
    for i, ch in enumerate(cleaned):
        if ch == "{":
            if depth == 0:
                start = i
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0 and start is not None:
                chunk = cleaned[start:i + 1]
                try:
                    obj = json.loads(chunk)
                    if isinstance(obj, dict):
                        return obj
                except ValueError:
                    continue
    return {"say": cleaned}


def _segments(command):
    """Split a shell line into the simple commands it chains together."""
    parts = re.split(r"\|\||&&|;|\||\n", command or "")
    return [p.strip() for p in parts if p.strip()]


def _first_words(segment):
    words = segment.split()
    i = 0
    while i < len(words) and words[i] in ("sudo", "pkexec", "env", "command",
                                          "time", "nice", "nohup", "xargs"):
        i += 1
    return words[i:] if i < len(words) else words


def is_read_only(command):
    """True only when every segment is an allowlisted read-only call."""
    # a redirection writes a file, however harmless the command looks; the
    # /dev/null idiom is stripped first because it writes nothing anywhere
    probe = re.sub(r"\d?&?>\s*/dev/null", " ", command or "")
    if re.search(r">|\btee\b|\bsed\s+-i", probe):
        return False
    segs = _segments(command)
    if not segs:
        return False
    for seg in segs:
        words = _first_words(seg)
        if not words:
            return False
        binary = os.path.basename(words[0])
        if binary not in READ_ONLY_BINS:
            verbs = READ_ONLY_VERBS.get(binary)
            if not verbs or len(words) < 2 or words[1] not in verbs:
                return False
        if binary == "find" and re.search(r"\s(-delete|-exec)\b", seg):
            return False
        if binary == "journalctl" and "--vacuum" in seg:
            return False
        if binary in ("sed", "awk") and " -i" in (" " + seg):
            return False
    return True


def assess_risk(command, model_risk=None):
    """Local classification. The model's word can raise the level, never lower it.

    Read-only commands are low by allowlist; anything that writes, installs,
    deletes or escalates is medium or high on its own merits.
    """
    command = command or ""
    if is_read_only(command):
        level = "low"
        reasons = ["قراءة فقط، ما كيبدل والو"]
    else:
        level = "low"
        reasons = []
        for pattern, lvl, why in DANGER_PATTERNS:
            if re.search(pattern, command):
                if RISK_ORDER[lvl] > RISK_ORDER[level]:
                    level = lvl
                if why not in reasons:
                    reasons.append(why)
        if level == "low" and any(tok in " " + command for tok in WRITE_TOKENS):
            level = "medium"
            reasons.append("كيكتب ولا كيبدل شي حاجة فالقرص")
        if not reasons:
            reasons.append("ما لقيتش فيه خطر واضح")
    if model_risk in RISK_ORDER and RISK_ORDER[model_risk] > RISK_ORDER[level]:
        level = model_risk
        reasons.append("الموديل شافو " + RISK_AR[model_risk])
    return level, " · ".join(reasons[:3]), reasons


def journal(line):
    """The journal strip both front-ends show: one line per decision."""
    stamp = time.strftime("%H:%M:%S")
    entry = "%s  %s" % (stamp, line)
    try:
        os.makedirs(os.path.dirname(JOURNAL_PATH), exist_ok=True)
        with open(JOURNAL_PATH, "a", encoding="utf-8") as fh:
            fh.write(entry + "\n")
    except OSError:
        pass
    return entry


def run_command(command, timeout=180):
    """Run an approved command. The caller has already shown it."""
    try:
        proc = subprocess.run(command, shell=True, capture_output=True, text=True,
                              timeout=timeout, executable="/bin/bash")
        out = (proc.stdout or "") + (proc.stderr or "")
        return proc.returncode, out
    except subprocess.TimeoutExpired:
        return 124, "الأمر تعدى الوقت المسموح (%ds) وتوقّف." % timeout
    except OSError as exc:
        return 127, "ما قدرتش ننفّذ الأمر: %s" % exc


def build_messages(request, history=None):
    msgs = [{"role": "system", "content": SYSTEM_PROMPT}]
    for item in history or []:
        msgs.append(item)
    msgs.append({"role": "user", "content": request})
    return msgs
