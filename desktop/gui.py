"""Local desktop interface for the Blood-backed converter."""
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
import threading
from desqueeze import convert

def main():
    root = tk.Tk()
    root.title("OpenDeSqueeze")
    root.geometry("640x320")
    fields = {}
    for row, (name, default) in enumerate([("Input", ""), ("Output", ""), ("Blood library", ""), ("Factor (x1000)", "1330")]):
        value = tk.StringVar(value=default)
        fields[name] = value
        ttk.Label(root, text=name).grid(row=row, column=0, padx=8, pady=8, sticky="w")
        ttk.Entry(root, textvariable=value).grid(row=row, column=1, sticky="ew")
        if row < 3:
            def choose(n=name, v=value):
                path = filedialog.asksaveasfilename(defaultextension=".mp4") if n == "Output" else filedialog.askopenfilename()
                if path:
                    v.set(path)
            ttk.Button(root, text="Browse", command=choose).grid(row=row, column=2, padx=8)
    root.columnconfigure(1, weight=1)
    preserve = tk.BooleanVar()
    ttk.Checkbutton(root, text="Preserve height", variable=preserve).grid(row=4, column=1, sticky="w")
    status = tk.StringVar(value="Ready")
    ttk.Label(root, textvariable=status).grid(row=6, column=1)
    import queue
    results = queue.Queue()
    def poll():
        try:
            error = results.get_nowait()
        except queue.Empty:
            root.after(100, poll)
            return
        button.config(state="normal")
        status.set("Failed" if error else "Complete")
        if error:
            messagebox.showerror("Conversion failed", error)
    def start():
        try:
            args = (fields["Input"].get(), fields["Output"].get(), int(fields["Factor (x1000)"].get()), preserve.get(), fields["Blood library"].get())
            if not all((args[0], args[1], args[4])):
                raise ValueError("Select input, output and library")
        except ValueError as exc:
            messagebox.showerror("Invalid settings", str(exc))
            return
        button.config(state="disabled")
        status.set("Converting...")
        def worker():
            try:
                convert(*args)
                results.put(None)
            except Exception as exc:
                results.put(str(exc))
        threading.Thread(target=worker, daemon=False).start()
        root.after(100, poll)
    button = ttk.Button(root, text="Convert", command=start)
    button.grid(row=5, column=1, pady=12)
    root.mainloop()

if __name__ == "__main__":
    main()
