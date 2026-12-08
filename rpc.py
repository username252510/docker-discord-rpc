import os
import time
from pypresence import Presence

env = os.environ
activity = dict(
    details=env.get("DETAILS"),
    state=env.get("STATE"),
    large_image=env.get("IMAGE_URL"),
    large_text=env.get("IMAGE_TEXT"),
    buttons=[{"label": env["BUTTON_LABEL"], "url": env["BUTTON_URL"]}],
)
# Discord rejects empty fields, so drop anything blank
activity = {k: v for k, v in activity.items() if v}

while True:
    try:
        rpc = Presence(env["CLIENT_ID"])
        rpc.connect()
        print("connected to Discord", flush=True)
        while True:
            rpc.update(**activity)
            time.sleep(15)
    except Exception as e:
        print(f"waiting for Discord ({e})", flush=True)
        time.sleep(10)
