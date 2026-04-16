#!/usr/bin/env python3
"""Eye break overlay — called by the menu bar app with --break."""

import sys
import tkinter as tk

BREAK_DURATION = 45  # seconds

try:
    from PIL import Image, ImageFilter, ImageTk
    HAS_PIL = True
except ImportError:
    HAS_PIL = False


def blurred_screenshot(w, h):
    if not HAS_PIL:
        return None
    try:
        from PIL import ImageGrab
        img = ImageGrab.grab()
        img = img.resize((w, h), Image.LANCZOS)
        blurred = img.filter(ImageFilter.GaussianBlur(radius=30))
        dark = Image.new("RGB", (w, h), (0, 0, 0))
        return ImageTk.PhotoImage(Image.blend(blurred, dark, alpha=0.55))
    except Exception:
        return None



def _raise_window_level():
    try:
        from AppKit import NSApp, NSApplication, NSScreen
        import Quartz
        NSApplication.sharedApplication()
        NSApp.setActivationPolicy_(0)
        NSApp.activateIgnoringOtherApps_(True)
        full_frame = NSScreen.mainScreen().frame()
        for win in NSApp.windows():
            win.setLevel_(Quartz.kCGScreenSaverWindowLevel)
            win.setFrame_display_(full_frame, True)
    except Exception:
        pass


def show_break():
    root = tk.Tk()
    root.title("Break Time")

    root.withdraw()
    root.update_idletasks()

    sw = root.winfo_screenwidth()
    sh = root.winfo_screenheight()

    root.geometry(f"{sw}x{sh}+0+0")
    root.overrideredirect(True)
    root.configure(bg="#0d0d0d")
    root.protocol("WM_DELETE_WINDOW", lambda: None)

    root.deiconify()
    root.update()

    _raise_window_level()
    root.lift()
    root.focus_force()
    root.attributes("-topmost", True)

    canvas = tk.Canvas(root, width=sw, height=sh,
                       highlightthickness=0, bg="#0d0d0d")
    canvas.pack(fill="both", expand=True)

    bg_photo = blurred_screenshot(sw, sh)
    if bg_photo:
        canvas.create_image(0, 0, anchor="nw", image=bg_photo)
        canvas._bg_photo = bg_photo

    cx, cy = sw // 2, sh // 2

    canvas.create_text(cx, cy - 200,
                       text="Eye Break",
                       font=("Helvetica", 54, "bold"), fill="#ffffff")
    canvas.create_text(cx, cy - 140,
                       text="Look away from the screen and relax your eyes",
                       font=("Helvetica", 20), fill="#999999")

    R = 100
    canvas.create_oval(cx - R, cy - R, cx + R, cy + R,
                       outline="#2a2a2a", width=10)
    arc = canvas.create_arc(cx - R, cy - R, cx + R, cy + R,
                            start=90, extent=360,
                            outline="#34d399", width=10, style="arc")
    count_text = canvas.create_text(cx, cy,
                                    text=str(BREAK_DURATION),
                                    font=("Helvetica", 80, "bold"),
                                    fill="#34d399")
    canvas.create_text(cx, cy + 130,
                       text="seconds remaining",
                       font=("Helvetica", 17), fill="#666666")

    # Skip button — rounded pill, low contrast
    skip_btn = tk.Button(
        root, text="Skip",
        font=("Helvetica", 14), fg="#555555", bg="#1e1e1e",
        activeforeground="#888888", activebackground="#1e1e1e",
        relief="flat", padx=24, pady=10, cursor="hand2",
        borderwidth=0, highlightthickness=0,
        command=root.destroy,
    )
    bw, bh, r = 100, 40, 20
    bx, by = cx - bw // 2, sh - 100
    canvas.create_arc(bx,          by,          bx+2*r, by+2*r,      start=90,  extent=90,  fill="#1e1e1e", outline="")
    canvas.create_arc(bx+bw-2*r,   by,          bx+bw,  by+2*r,      start=0,   extent=90,  fill="#1e1e1e", outline="")
    canvas.create_arc(bx,          by+bh-2*r,   bx+2*r, by+bh,       start=180, extent=90,  fill="#1e1e1e", outline="")
    canvas.create_arc(bx+bw-2*r,   by+bh-2*r,   bx+bw,  by+bh,       start=270, extent=90,  fill="#1e1e1e", outline="")
    canvas.create_rectangle(bx+r, by,   bx+bw-r, by+bh, fill="#1e1e1e", outline="")
    canvas.create_rectangle(bx,   by+r, bx+bw,   by+bh-r, fill="#1e1e1e", outline="")
    canvas.create_window(cx, by + bh // 2, window=skip_btn)

    remaining = [BREAK_DURATION]

    def tick():
        remaining[0] -= 1
        n = remaining[0]
        canvas.itemconfig(count_text, text=str(n))
        canvas.itemconfig(arc, extent=360 * n / BREAK_DURATION)
        if n <= 0:
            root.destroy()
        else:
            root.after(1000, tick)

    root.after(1000, tick)
    root.mainloop()


if __name__ == "__main__":
    if "--break" in sys.argv:
        show_break()
