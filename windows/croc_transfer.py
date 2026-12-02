"""Croc-backed, eight-digit transfers. No shell, LAN discovery or custom protocol.

The Qt controller owns the subprocess lifetime; the small filesystem helpers are
also importable without Qt for validation and build-time tests.
"""
from __future__ import annotations

import os
import re
import secrets
import shutil
import stat
import sys
import tempfile
from pathlib import Path

try:
    from PySide6.QtCore import QObject, QProcess, QProcessEnvironment, QTimer, Signal
except ImportError:
    QObject = None


def valid_code(code: str) -> bool:
    return bool(re.fullmatch(r"[0-9]{8}", code))


def find_croc(explicit: str | None = None) -> str | None:
    name = "croc.exe" if sys.platform == "win32" else "croc"
    root = Path(__file__).resolve().parent.parent
    candidates = [explicit, os.environ.get("YECATZ_CROC_PATH")]
    if getattr(sys, "frozen", False):
        candidates.extend([str(Path(getattr(sys, "_MEIPASS", Path(sys.executable).parent)) / name),
                           str(Path(sys.executable).parent / name)])
    candidates.extend([str(root / "vendor" / "croc" / "windows-x64" / name),
                       str(root / "vendor" / "croc" / "macos-arm64" / name),
                       shutil.which(name), "/opt/homebrew/bin/croc", "/usr/local/bin/croc"])
    for candidate in candidates:
        if candidate and Path(candidate).is_file() and os.access(candidate, os.X_OK):
            return str(Path(candidate).resolve())
    return None


def regular_file(path: Path) -> bool:
    try:
        return stat.S_ISREG(path.lstat().st_mode)
    except OSError:
        return False


def process_environment(code: str, config: Path) -> dict[str, str]:
    # Do not inherit a CLI user's saved relay/local-only/overwrite preferences.
    env = {k: v for k, v in os.environ.items() if not k.startswith("CROC_")}
    env.update(CROC_SECRET=code, CROC_CONFIG_DIR=str(config),
               XDG_CONFIG_HOME=str(config), CROC_NO_UPDATE_CHECK="1", NO_COLOR="1")
    return env


def process_arguments(*, source: Path | None = None, relay: str | None = None) -> list[str]:
    args = ["--yes", "--ignore-stdin", "--disable-clipboard", "--local=false",
            "--overwrite=false", "--ask=false"]
    if relay:
        args += ["--relay", relay, "--relay6", ""]
    if source is not None:
        # An absolute path and an argument terminator also handle names like -n.txt.
        args += ["send", "--no-local", "--", str(source.absolute())]
    return args


def transfer_error(diagnostic: str) -> str:
    lower = diagnostic.lower()
    if any(word in lower for word in ("flag provided but not defined", "unknown flag", "invalid flag", "need to set the environmental variable")):
        return "传文件组件版本不兼容，请重新安装完整版本。"
    if any(word in lower for word in ("code is too short", "incorrect password", "pake", "authentication failed")):
        return "连接码没有对上。核对 8 位数字后重试。"
    if any(word in lower for word in ("connect", "dial tcp", "no such host", "network", "timeout", "relay")):
        return "暂时连不上中转。检查联网状态，或换个网络重试。"
    return "没传成功。检查对方连接码、联网状态，或换个网络重试。"


def send_completed(diagnostic: str, empty_file: bool = False) -> bool:
    # croc can exit 0 after printing usage instead of transferring anything.
    return bool(re.search(r"100%\s*\|", diagnostic)) or (empty_file and "Sending '" in diagnostic and " (0 B)" in diagnostic)


def publish_received(staging: Path, directory: Path) -> Path:
    """Publish exactly one regular file, without ever replacing an existing name."""
    entries = list(staging.iterdir())
    if len(entries) != 1 or not regular_file(entries[0]):
        raise ValueError("这次只接收一个普通文件。文件夹和链接不支持。")
    source = entries[0]
    name = source.name
    if name in {".", ".."} or any(c in name for c in ("/", "\\", "\x00")):
        raise ValueError("文件名不正确。")
    destination = directory / name
    try:
        if sys.platform == "win32":
            # Windows rename fails if the target exists, unlike POSIX rename.
            os.rename(source, destination)
        else:
            # Staging is inside the selected destination, hence on the same volume.
            os.link(source, destination, follow_symlinks=False)
            source.unlink()
    except FileExistsError:
        raise FileExistsError("保存位置已有同名文件，请换一个文件夹后重新接收。") from None
    return destination


if QObject is not None:
    class CrocTransfer(QObject):
        state_changed = Signal(str)
        notice = Signal(str)
        code_ready = Signal(str)
        received = Signal(str)

        def __init__(self, parent=None, *, executable=None, relay=None):
            super().__init__(parent)
            self.state = "idle"
            self.code = ""
            self.last_error = ""
            self._executable = executable
            self._relay = relay or os.environ.get("YECATZ_CROC_RELAY")
            self._process = None
            self._serial = 0
            self._jobs = {}

        @property
        def accepts_files(self):
            return self.state == "ready"

        def _set_state(self, value):
            self.state = value
            self.state_changed.emit(value)

        def _available(self):
            executable = find_croc(self._executable)
            if not executable:
                self.notice.emit("没有找到传文件组件 croc。请安装完整版本，或安装 croc 后重试。")
            return executable

        def prepare_to_send(self):
            if self.state != "idle":
                return
            if self._available():
                self.code = ""
                self._set_state("ready")
                self.notice.emit("把一个文件放进纸箱，我来送。")

        def send(self, path):
            if self.state != "ready":
                return
            source = Path(path).expanduser().absolute()
            if not regular_file(source):
                self.notice.emit("这次只寄一个普通文件。文件夹可以先压缩。")
                return
            executable = self._available()
            if not executable:
                self._set_state("idle")
                return
            code = f"{secrets.randbelow(100_000_000):08d}"
            self._start(executable, code, "sending", source=source)

        def receive(self, code, directory):
            if self.state != "idle":
                return
            code = code.strip()
            if not valid_code(code):
                self.notice.emit("连接码是 8 位数字。")
                return
            destination = Path(directory).expanduser().resolve()
            if not destination.is_dir():
                self.notice.emit("请先选择一个保存文件夹。")
                return
            executable = self._available()
            if executable:
                self._start(executable, code, "receiving", destination=destination)

        def _start(self, executable, code, mode, *, source=None, destination=None):
            try:
                source_is_empty = source is not None and source.stat().st_size == 0
                config = Path(tempfile.mkdtemp(prefix="yecatz-croc-config-"))
                staging = (Path(tempfile.mkdtemp(prefix=".yecatz-incoming-", dir=destination))
                           if destination else None)
            except OSError:
                if "config" in locals():
                    shutil.rmtree(config, ignore_errors=True)
                self._set_state("idle")
                self.notice.emit("无法准备保存位置，请检查文件夹权限。")
                return
            self._serial += 1
            serial = self._serial
            process = QProcess(self)
            env = QProcessEnvironment()
            for key, value in process_environment(code, config).items():
                env.insert(key, value)
            process.setProcessEnvironment(env)
            process.setProgram(executable)
            process.setArguments(process_arguments(source=source, relay=self._relay))
            process.setWorkingDirectory(str(staging if staging else source.parent))
            process.setStandardInputFile(os.devnull)
            process.setProcessChannelMode(QProcess.ProcessChannelMode.MergedChannels)
            diagnostic = bytearray()
            def read_output():
                diagnostic.extend(bytes(process.readAllStandardOutput()))
                if len(diagnostic) > 8192:
                    del diagnostic[:-8192]
            process.readyReadStandardOutput.connect(read_output)
            self._process = process
            self._jobs[process] = (config, staging)
            self.code = code if mode == "sending" else ""
            self.last_error = ""
            self._set_state(mode)
            timer = QTimer(process)
            timer.setSingleShot(True)
            timer.setInterval(30 * 60 * 1000)

            def cleanup():
                job = self._jobs.pop(process, None)
                if job:
                    for folder in job:
                        if folder:
                            shutil.rmtree(folder, ignore_errors=True)
                timer.stop()
                process.deleteLater()

            def done(exit_code, exit_status):
                if process not in self._jobs:
                    return
                read_output()
                text = diagnostic.decode("utf-8", errors="replace").replace(code, "[CODE]")
                if serial == self._serial:
                    message = transfer_error(text)
                    self.last_error = text
                    if exit_code == 0 and exit_status == QProcess.ExitStatus.NormalExit:
                        if mode == "sending" and send_completed(text, empty_file=source_is_empty):
                            message = "送到了。"
                            self.last_error = ""
                        elif mode == "receiving":
                            try:
                                saved = publish_received(staging, destination)
                                message = f"收到了：{saved.name}"
                                self.last_error = ""
                                self.received.emit(str(saved))
                            except (OSError, ValueError) as error:
                                message = str(error) if isinstance(error, (FileExistsError, ValueError)) else "文件已传来，但保存失败。请换个文件夹重试。"
                    self._process = None
                    self.code = ""
                    self._set_state("idle")
                    self.notice.emit(message)
                cleanup()

            def failed(error):
                if error == QProcess.ProcessError.FailedToStart:
                    done(-1, QProcess.ExitStatus.CrashExit)

            def started():
                timer.start()
                if serial == self._serial and mode == "sending":
                    self.code_ready.emit(code)

            def timed_out():
                if serial == self._serial:
                    self.cancel()
                    self.notice.emit("等待太久了。重新寄一次吧。")

            process.started.connect(started)
            process.finished.connect(done)
            process.errorOccurred.connect(failed)
            timer.timeout.connect(timed_out)
            process.start()

        def cancel(self):
            self._serial += 1
            process, self._process = self._process, None
            if process and process.state() != QProcess.ProcessState.NotRunning:
                process.terminate()
                def force_stop():
                    if process in self._jobs and process.state() != QProcess.ProcessState.NotRunning:
                        process.kill()
                QTimer.singleShot(1500, force_stop)
            self.code = ""
            self._set_state("idle")

        def shutdown(self):
            self.cancel()
            for process in list(self._jobs):
                if process.state() != QProcess.ProcessState.NotRunning:
                    process.kill()
                    process.waitForFinished(1000)
                job = self._jobs.pop(process, None)
                if job:
                    for folder in job:
                        if folder:
                            shutil.rmtree(folder, ignore_errors=True)
