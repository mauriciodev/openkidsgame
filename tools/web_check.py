"""Open the exported web game in headless Chromium, click through it and take screenshots.

Export the game first, then run: uv run tools/web_check.py
Look at the pictures in build/web_check/ afterwards. Exits with 1 on browser errors.
"""

import asyncio
import base64
import functools
import http.server
import itertools
import json
import shutil
import subprocess
import sys
import threading
import urllib.request
from pathlib import Path

import websockets

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "build" / "web"
OUT = ROOT / "build" / "web_check"
BROWSERS = ("chromium", "chromium-browser", "google-chrome")
DEBUG_PORT = 9333
LOAD_SECONDS = 8
PORTRAIT = (540, 960)
LANDSCAPE = (1200, 600)


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


class Browser:
    def __init__(self, socket):
        self.socket = socket
        self.errors = []
        self._ids = itertools.count(1)
        self._waiting = {}

    async def listen(self):
        async for raw in self.socket:
            message = json.loads(raw)
            if "id" in message:
                self._waiting.pop(message["id"]).set_result(message)
            elif message["method"] == "Runtime.exceptionThrown":
                self.errors.append(json.dumps(message["params"])[:400])
            elif message["method"] == "Runtime.consoleAPICalled":
                params = message["params"]
                text = " ".join(str(arg.get("value")) for arg in params["args"])
                print(f"[{params['type']}] {text[:300]}")
                if params["type"] == "error":
                    self.errors.append(text)

    async def send(self, method, **params):
        number = next(self._ids)
        future = asyncio.get_running_loop().create_future()
        self._waiting[number] = future
        await self.socket.send(json.dumps({"id": number, "method": method, "params": params}))
        reply = await asyncio.wait_for(future, 30)
        if "error" in reply:
            raise RuntimeError(f"{method}: {reply['error']}")
        return reply["result"]

    async def resize(self, size):
        await self.send(
            "Emulation.setDeviceMetricsOverride",
            width=size[0], height=size[1], deviceScaleFactor=1, mobile=False,
        )
        await asyncio.sleep(1.5)

    async def click(self, x, y):
        at = {"x": x, "y": y, "button": "left", "clickCount": 1}
        await self.send("Input.dispatchMouseEvent", type="mouseMoved", x=x, y=y)
        await self.send("Input.dispatchMouseEvent", type="mousePressed", **at)
        await asyncio.sleep(0.12)
        await self.send("Input.dispatchMouseEvent", type="mouseReleased", **at)

    async def drag(self, start, end, steps=8):
        """Slide one finger across the screen."""
        for step in range(steps + 1):
            x, y = (a + (b - a) * step / steps for a, b in zip(start, end))
            kind = "touchMove" if step else "touchStart"
            await self.send("Input.dispatchTouchEvent", type=kind, touchPoints=[{"x": x, "y": y}])
            await asyncio.sleep(0.05)
        await self.send("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[])

    async def follow_link(self, link):
        await self.send("Runtime.evaluate", expression=f"location.hash = '{link}'")
        await asyncio.sleep(1)

    async def expect(self, expression, wanted):
        """Record an error if a JavaScript expression has another value."""
        reply = await self.send("Runtime.evaluate", expression=expression, returnByValue=True)
        value = reply["result"].get("value")
        if value != wanted:
            self.errors.append(f"{expression} is {value!r} instead of {wanted!r}")

    async def screenshot(self, name):
        result = await self.send("Page.captureScreenshot", format="png")
        path = OUT / f"{name}.png"
        path.write_bytes(base64.b64decode(result["data"]))
        print(f"saved {path.relative_to(ROOT)}")


async def find_page():
    for _ in range(40):
        await asyncio.sleep(0.5)
        try:
            with urllib.request.urlopen(f"http://127.0.0.1:{DEBUG_PORT}/json", timeout=2) as reply:
                for target in json.load(reply):
                    if target["type"] == "page":
                        return target["webSocketDebuggerUrl"]
        except OSError:
            pass
    raise RuntimeError("the browser did not start")


async def play(url):
    async with websockets.connect(await find_page(), max_size=None) as socket:
        browser = Browser(socket)
        listener = asyncio.create_task(browser.listen())
        await browser.send("Runtime.enable")
        await browser.send("Page.enable")
        await browser.resize(PORTRAIT)
        # Start from a game's own link, as if someone had shared it.
        await browser.send("Page.navigate", url=url + "#jigsaw")
        await asyncio.sleep(LOAD_SECONDS)
        await browser.screenshot("jigsaw_1_pictures")
        await browser.click(158, 445)  # the first picture
        await asyncio.sleep(0.5)
        await browser.screenshot("jigsaw_2_pieces")
        await browser.click(158, 670)  # nine pieces
        await asyncio.sleep(0.5)
        await browser.screenshot("jigsaw_3_portrait")
        await browser.resize(LANDSCAPE)
        await browser.screenshot("jigsaw_4_landscape")

        await browser.resize(PORTRAIT)
        await browser.click(63, 63)  # the exit button
        await asyncio.sleep(1)
        await browser.expect("location.hash", "")
        await browser.screenshot("home_1_portrait")
        await browser.click(363, 63)  # the full screen button
        await asyncio.sleep(1)
        await browser.expect("document.fullscreenElement != null", True)
        await browser.screenshot("home_1b_full_screen")
        await browser.click(363, 63)
        await asyncio.sleep(1)
        await browser.expect("document.fullscreenElement != null", False)
        await browser.resize(LANDSCAPE)
        await browser.screenshot("home_2_landscape")

        await browser.resize(PORTRAIT)
        await browser.click(140, 230)  # the first game card
        await asyncio.sleep(1)
        await browser.expect("location.hash", "#party_path")
        for x in (120, 270):  # two players
            await browser.click(x, 445)
        await browser.click(270, 730)  # start
        await asyncio.sleep(1)
        await browser.drag((480, 400), (60, 400))  # look ahead on the board
        await browser.screenshot("party_path_dragged")
        await browser.click(345, 863)  # the die
        await asyncio.sleep(1.5)
        await browser.screenshot("party_path")

        await browser.send("Runtime.evaluate", expression="history.back()")
        await asyncio.sleep(1)
        await browser.expect("location.hash", "")
        await browser.screenshot("home_3_after_back")

        await browser.follow_link("#memory")
        await browser.click(110, 300)  # a card
        await asyncio.sleep(0.6)
        await browser.screenshot("memory_1_portrait")
        await browser.resize(LANDSCAPE)
        await browser.screenshot("memory_2_landscape")

        await browser.resize(PORTRAIT)
        await browser.follow_link("#balloons")
        await asyncio.sleep(2)
        # Balloons move, so tap across the screen to hit some.
        for y in (350, 550, 750):
            for x in (100, 270, 440):
                await browser.click(x, y)
        await browser.screenshot("balloons_1_portrait")
        await browser.resize(LANDSCAPE)
        await browser.screenshot("balloons_2_landscape")

        await browser.resize(PORTRAIT)
        await browser.follow_link("#find_animal")
        await browser.screenshot("find_animal_1_portrait")
        await browser.resize(LANDSCAPE)
        await browser.screenshot("find_animal_2_landscape")

        await browser.resize(PORTRAIT)
        await browser.follow_link("#build_animal")
        await browser.screenshot("build_animal_1_portrait")
        await browser.resize(LANDSCAPE)
        await browser.screenshot("build_animal_2_landscape")

        await browser.resize(PORTRAIT)
        await browser.follow_link("#piano")
        await browser.click(385, 175)  # the third song
        await browser.click(165, 900)  # its first key, twice
        await browser.click(165, 900)
        await asyncio.sleep(0.6)
        await browser.screenshot("piano_1_portrait")
        await browser.resize(LANDSCAPE)
        for letter in "ST":  # hold a white and a black key on the keyboard
            await browser.send(
                "Input.dispatchKeyEvent", type="keyDown", code=f"Key{letter}",
                key=letter.lower(), windowsVirtualKeyCode=ord(letter),
            )
        await asyncio.sleep(0.3)
        await browser.screenshot("piano_2_landscape")
        listener.cancel()
        return browser.errors


def main():
    if not (WEB / "index.html").exists():
        sys.exit("build/web/index.html is missing. Export the game first.")
    program = next(filter(None, map(shutil.which, BROWSERS)), None)
    if program is None:
        sys.exit("Chromium or Chrome is required.")
    OUT.mkdir(parents=True, exist_ok=True)

    handler = functools.partial(QuietHandler, directory=WEB)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    browser = subprocess.Popen(
        [
            program, "--headless=new", f"--user-data-dir={OUT / 'profile'}", "--no-first-run",
            "--enable-unsafe-swiftshader", "--use-angle=swiftshader",
            f"--remote-debugging-port={DEBUG_PORT}", "about:blank",
        ],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    try:
        errors = asyncio.run(play(f"http://127.0.0.1:{server.server_port}/index.html"))
    finally:
        browser.terminate()
        browser.wait(10)
        server.shutdown()
    if errors:
        sys.exit(f"{len(errors)} browser errors:\n" + "\n".join(errors))
    print("No browser errors. Check the screenshots.")


if __name__ == "__main__":
    main()
