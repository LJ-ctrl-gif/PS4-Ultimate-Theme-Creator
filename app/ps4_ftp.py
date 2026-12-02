"""Read-only, private-LAN GoldHEN FTP directory browsing."""
from __future__ import annotations

import ftplib
import ipaddress
import posixpath
import socket

MEDIA_EXTENSIONS = {
    ".png", ".jpg", ".jpeg", ".bmp", ".webp", ".gif", ".dds",
    ".mp3", ".wav", ".ogg", ".flac", ".m4a", ".aac", ".opus",
    ".wma", ".at9", ".vag", ".mp4", ".mov", ".mkv", ".webm", ".avi", ".m4v", ".gif", ".apng", ".wmv", ".flv",
}


def _connection_error_message(exc: BaseException, action: str) -> str:
    """Return actionable, non-sensitive diagnostics for common FTP failures."""
    if isinstance(exc, (socket.timeout, TimeoutError)):
        return "GoldHEN FTP " + action + " timed out. Check that the PS4 is awake, FTP is enabled, and both devices are on the same Wi-Fi."
    if isinstance(exc, ConnectionRefusedError):
        return "The PS4 refused the FTP connection. Enable GoldHEN FTP and confirm that it is listening on port 2121."
    if isinstance(exc, ftplib.error_perm):
        return "GoldHEN FTP denied access to that folder or file. Try a folder the FTP account can read."
    if isinstance(exc, (ftplib.error_temp, ftplib.error_reply, ftplib.error_proto)):
        return "GoldHEN FTP returned an unexpected response while trying to " + action + ". Check the selected folder or file."
    if isinstance(exc, OSError):
        return "Could not reach the PS4 over the local network. Check its IP address, Wi-Fi connection, and port 2121."
    return "Could not " + action + " through GoldHEN FTP. Check the PS4 IP, port 2121, and that FTP is enabled."


def validate_target(host: str, port: int, path: str) -> tuple[str, int, str]:
    try:
        address = ipaddress.ip_address(host.strip())
    except ValueError as exc:
        raise ValueError("Enter the PS4's numeric IP address.") from exc
    # ipaddress.is_private also includes several special-purpose ranges.
    # GoldHEN FTP is intended for a trusted home LAN, so allow RFC 1918 only.
    private_lan_ranges = (
        ipaddress.ip_network("10.0.0.0/8"),
        ipaddress.ip_network("172.16.0.0/12"),
        ipaddress.ip_network("192.168.0.0/16"),
    )
    if address.version != 4 or not any(address in network for network in private_lan_ranges):
        raise ValueError("FTP browsing is limited to RFC 1918 private IPv4 LAN addresses.")
    if port != 2121:
        raise ValueError("GoldHEN FTP uses port 2121.")
    normalized = posixpath.normpath("/" + str(path or "/").lstrip("/"))
    if any(ord(char) < 32 or ord(char) == 127 for char in str(path)) or any(part == ".." for part in str(path).split("/")):
        raise ValueError("Invalid PS4 folder path.")
    return str(address), port, normalized


def list_media(host: str, port: int = 2121, path: str = "/", timeout: float = 4.0) -> dict:
    host, port, path = validate_target(host, port, path)
    ftp = ftplib.FTP()
    try:
        ftp.connect(host, port, timeout=timeout)
        ftp.login()
        ftp.cwd(path)
        names = ftp.nlst()
        entries = []
        for raw in names[:200]:
            name = raw.rstrip("/").split("/")[-1]
            if not name or name in {".", ".."} or any(c in name for c in "\\r\\n\\x00"):
                continue
            is_dir = False
            try:
                ftp.cwd(posixpath.join(path, name))
                ftp.cwd(path)
                is_dir = True
            except ftplib.all_errors:
                try:
                    ftp.cwd(path)
                except ftplib.all_errors:
                    pass
            ext = posixpath.splitext(name)[1].lower()
            if is_dir or ext in MEDIA_EXTENSIONS:
                entries.append({"name": name, "path": posixpath.join(path, name), "directory": is_dir, "media": ext in MEDIA_EXTENSIONS})
        return {"host": host, "port": port, "path": path, "entries": entries, "read_only": True}
    except (ftplib.all_errors + (OSError, TimeoutError)) as exc:
        raise ValueError(_connection_error_message(exc, "browse")) from exc
    finally:
        try:
            ftp.quit()
        except Exception:
            pass


def download_media(host: str, port: int, path: str, max_bytes: int = 512 * 1024 * 1024) -> tuple[str, bytes]:
    """Download one whitelisted media file from the private PS4 FTP server."""
    host, port, normalized = validate_target(host, port, path)
    name = posixpath.basename(normalized)
    if not name or name in {".", ".."} or posixpath.dirname(normalized) == normalized:
        raise ValueError("Choose a media file, not a folder.")
    if posixpath.splitext(name)[1].lower() not in MEDIA_EXTENSIONS:
        raise ValueError("That file type is not supported.")
    ftp = ftplib.FTP()
    chunks: list[bytes] = []
    total = 0
    try:
        ftp.connect(host, port, timeout=8.0)
        ftp.login()
        def receive(block: bytes) -> None:
            nonlocal total
            total += len(block)
            if total > max_bytes:
                raise ValueError("The selected file exceeds the 512 MB import limit.")
            chunks.append(block)
        ftp.retrbinary(f"RETR {normalized}", receive, blocksize=64 * 1024)
        if not total:
            raise ValueError("The selected file is empty.")
        return name, b"".join(chunks)
    except ValueError:
        raise
    except (ftplib.all_errors + (OSError, TimeoutError)) as exc:
        raise ValueError(_connection_error_message(exc, "download that file")) from exc
    finally:
        try:
            ftp.quit()
        except Exception:
            pass
