"use client";
import {useState} from "react";

export function CopyButton({code, label, source = false}: {code:string; label?:string; source?:boolean}) {
  const [status,setStatus] = useState("");
  async function copy(button:HTMLButtonElement) {
    try {
      await navigator.clipboard.writeText(code);
      setStatus("Copied");
    } catch {
      // The embedded browser may block clipboard writes. Leave the exact
      // visible file selected for the system's Copy action in that case.
      const target = button.closest(".span-code")?.querySelector("pre code");
      const selection = window.getSelection();
      if (!selection || !target || target.textContent !== code) {
        setStatus("Select code to copy");
        return;
      }
      const range = document.createRange();
      range.selectNodeContents(target);
      selection.removeAllRanges();
      selection.addRange(range);
      setStatus("Selected · copy manually");
    }
  }
  return <>
    <button type="button" aria-label={label}
      className={"docs-pill docs-pill-segment h-7 px-3 text-xs"+(source?" ms-auto":"")}
      onClick={event=>copy(event.currentTarget)}>
      {status||(source?"Copy code":"Copy")}
    </button>
    <span className="sr-only" role="status">{status}</span>
  </>;
}
