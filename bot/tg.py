#!/usr/bin/env python3
"""Telegram-бот правок для Roblox-игры (@Roblox_development_bot).

Токен берётся ТОЛЬКО из переменной окружения TG_TOKEN (в файлы не сохраняется).

Команды:
  python3 tg.py poll                 — забрать новые сообщения (offset в state.json),
                                       фото/видео/документы скачать в media/, вывести JSON
  python3 tg.py send CHAT TEXT       — отправить текст в чат (TEXT можно "-" = читать из stdin)
  python3 tg.py allow CHAT           — разрешить чат
  python3 tg.py deny CHAT            — убрать чат из разрешённых
  python3 tg.py status               — показать state.json (разрешённые/ожидающие чаты)
  python3 tg.py me                   — проверить токен (getMe)

Состояние: state.json рядом со скриптом (или в папке из TG_STATE_DIR):
  offset, allowed {chat_id: описание}, allowed_usernames, allowed_invites,
  pending {chat_id: описание} — чаты, ждущие решения администратора.
"""
import json, os, sys, time, urllib.request, urllib.parse

BASE_DIR = os.environ.get("TG_STATE_DIR") or os.path.dirname(os.path.abspath(__file__))
STATE = os.path.join(BASE_DIR, "state.json")
MEDIA = os.path.join(BASE_DIR, "media")
DEFAULT_STATE = {
    "offset": 0,
    "allowed": {},
    # заранее разрешённые: личка @KlimentK и группа по ссылке-приглашению
    "allowed_usernames": ["KlimentK"],
    "allowed_invites": ["https://t.me/+6JKfqilLiXthMzIy"],
    "pending": {},
}


def token():
    t = os.environ.get("TG_TOKEN", "").strip()
    if not t:
        sys.exit("Нет TG_TOKEN в окружении")
    return t


def api(method, params=None, timeout=30):
    url = f"https://api.telegram.org/bot{token()}/{method}"
    data = urllib.parse.urlencode(params or {}).encode()
    with urllib.request.urlopen(urllib.request.Request(url, data=data), timeout=timeout) as r:
        res = json.load(r)
    if not res.get("ok"):
        raise RuntimeError(f"{method}: {res}")
    return res["result"]


def load():
    if os.path.exists(STATE):
        with open(STATE, encoding="utf-8") as f:
            s = json.load(f)
        for k, v in DEFAULT_STATE.items():
            s.setdefault(k, v)
        return s
    return json.loads(json.dumps(DEFAULT_STATE))


def save(s):
    tmp = STATE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(s, f, ensure_ascii=False, indent=1)
    os.replace(tmp, STATE)


def chat_desc(chat):
    name = chat.get("title") or " ".join(filter(None, [chat.get("first_name"), chat.get("last_name")]))
    if chat.get("username"):
        name += f" @{chat['username']}"
    return f"{chat.get('type')}: {name}".strip()


def download(file_id, prefix):
    os.makedirs(MEDIA, exist_ok=True)
    try:
        info = api("getFile", {"file_id": file_id})
    except Exception as e:  # файлы >20 МБ Bot API не отдаёт
        return f"НЕ СКАЧАНО: {e}"
    path = info["file_path"]
    ext = os.path.splitext(path)[1] or ""
    local = os.path.join(MEDIA, f"{prefix}{ext}")
    url = f"https://api.telegram.org/file/bot{token()}/{path}"
    with urllib.request.urlopen(url, timeout=120) as r, open(local, "wb") as f:
        f.write(r.read())
    return local


def is_allowed(s, msg):
    chat = msg["chat"]
    cid = str(chat["id"])
    if cid in s["allowed"]:
        return True
    # личка с разрешённым username — разрешаем автоматически и запоминаем id
    if chat.get("type") == "private" and (chat.get("username") or "") in s["allowed_usernames"]:
        s["allowed"][cid] = chat_desc(chat)
        return True
    # группа, куда бота добавил (или где пишет) разрешённый пользователь, —
    # это группа по ссылке-приглашению из allowed_invites (Bot API не даёт сверить ссылку напрямую)
    if chat.get("type") in ("group", "supergroup"):
        if (msg.get("from", {}).get("username") or "") in s["allowed_usernames"]:
            s["allowed"][cid] = chat_desc(chat) + " (группа по приглашению)"
            return True
    return False


def poll():
    s = load()
    updates = api("getUpdates", {"offset": s["offset"], "timeout": 0, "limit": 100})
    out = []
    for u in updates:
        s["offset"] = u["update_id"] + 1
        msg = u.get("message") or u.get("edited_message") or u.get("channel_post")
        if not msg:
            continue
        chat = msg["chat"]
        cid = str(chat["id"])
        frm = msg.get("from", {})
        item = {
            "update_id": u["update_id"],
            "chat_id": cid,
            "chat": chat_desc(chat),
            "from": " ".join(filter(None, [frm.get("first_name"), frm.get("last_name")]))
                    + (f" @{frm['username']}" if frm.get("username") else ""),
            "date": time.strftime("%Y-%m-%d %H:%M:%S", time.gmtime(msg["date"])) + " UTC",
            "edited": "edited_message" in u,
            "text": msg.get("text") or msg.get("caption") or "",
            "media": [],
        }
        allowed = is_allowed(s, msg)
        item["allowed"] = allowed
        if "new_chat_members" in msg:
            item["event"] = "added_to_chat"
        if msg.get("voice") or msg.get("audio") or msg.get("video_note"):
            item["voice"] = True
        if allowed:
            pre = f"{cid}_{msg['message_id']}"
            if msg.get("photo"):
                item["media"].append(download(msg["photo"][-1]["file_id"], pre + "_photo"))
            if msg.get("video"):
                item["media"].append(download(msg["video"]["file_id"], pre + "_video"))
            if msg.get("animation"):
                item["media"].append(download(msg["animation"]["file_id"], pre + "_anim"))
            if msg.get("document"):
                item["media"].append(download(msg["document"]["file_id"], pre + "_doc"))
        else:
            s["pending"][cid] = chat_desc(chat)
        out.append(item)
    save(s)
    print(json.dumps(out, ensure_ascii=False, indent=1))


def send(chat, text):
    if text == "-":
        text = sys.stdin.read()
    for i in range(0, len(text), 4000):
        api("sendMessage", {"chat_id": chat, "text": text[i:i + 4000]})
    print("sent")


def allow(chat):
    s = load()
    s["allowed"][str(chat)] = s["pending"].pop(str(chat), "разрешён вручную")
    save(s)
    print("allowed", chat)


def deny(chat):
    s = load()
    s["allowed"].pop(str(chat), None)
    save(s)
    print("denied", chat)


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    cmd = a[0]
    if cmd == "poll":
        poll()
    elif cmd == "send" and len(a) >= 3:
        send(a[1], " ".join(a[2:]))
    elif cmd == "allow" and len(a) == 2:
        allow(a[1])
    elif cmd == "deny" and len(a) == 2:
        deny(a[1])
    elif cmd == "status":
        print(json.dumps(load(), ensure_ascii=False, indent=1))
    elif cmd == "me":
        print(json.dumps(api("getMe"), ensure_ascii=False))
    else:
        sys.exit(__doc__)
