// Claude.swift karşılığı. Claude Code'u görünmez bir süreç olarak çağırır (`claude -p`).
// API anahtarı gerekmez; abonelik oturumu kullanılır. Varsayılan dev sistem promptu yerine kendi
// kısa promptumuz gider, araçlar/MCP/ayarlar kapalı, oturum kaydı yok: token az gider.
import { Depo } from "./depo.ts";
import { type Dil, DilAyar } from "./dil.ts";
import * as P from "./istemler.ts";
import { yerel } from "./yerel.ts";

export interface Yanit {
  text: string;
  usage: Record<string, unknown>;
  cost: number;
  model: string;
}

export class ClaudeHatasi extends Error {
  constructor(
    public tur: "bulunamadi" | "basarisiz",
    mesaj: string,
  ) {
    super(mesaj);
  }
}

const sec = (d: Dil, tr: string, az: string, en: string) => (d === "tr" ? tr : d === "az" ? az : en);

export const Claude = {
  correctionPrompt: (d: Dil = DilAyar.yazi) => sec(d, P.correctionPromptTR, P.correctionPromptAZ, P.correctionPromptEN),
  notesPrompt: (d: Dil = DilAyar.yazi) => sec(d, P.notesPromptTR, P.notesPromptAZ, P.notesPromptEN),
  inspirationPrompt: (d: Dil = DilAyar.yazi) => sec(d, P.inspirationPromptTR, P.inspirationPromptAZ, P.inspirationPromptEN),
  editorPrompt: (d: Dil = DilAyar.yazi) => sec(d, P.editorPromptTR, P.editorPromptAZ, P.editorPromptEN),
  emptyPageInput: (d: Dil = DilAyar.yazi) => sec(d, P.emptyPageInputTR, P.emptyPageInputAZ, P.emptyPageInputEN),

  /** Bulunan claude'un yolu (yoksa null). Açılışta bir kez sorulur; Ayarlar'dan yeniden denenir. */
  yol: null as string | null,
  async bul() {
    this.yol = await yerel.claudeBul().catch(() => null);
    return this.yol;
  },

  async run(model: string, system: string, input: string, effort?: string, timeout = 120): Promise<Yanit> {
    let ham: string;
    try {
      ham = await yerel.claude({ model, sistem: system, girdi: input, efor: effort, sure: timeout, calisma: Depo.meta });
    } catch (e) {
      const m = String(e);
      if (m.includes("bulunamadi")) throw new ClaudeHatasi("bulunamadi", m);
      throw new ClaudeHatasi("basarisiz", m);
    }
    let obj: Record<string, unknown>;
    try {
      // Bazı sürümler JSON'dan önce uyarı satırı basabilir: ilk { ile son } arası.
      const a = ham.indexOf("{"),
        b = ham.lastIndexOf("}");
      obj = JSON.parse(a >= 0 && b > a ? ham.slice(a, b + 1) : ham);
    } catch {
      throw new ClaudeHatasi("basarisiz", ham.slice(0, 400) || "çıktı yok");
    }
    if (obj["is_error"] === true) throw new ClaudeHatasi("basarisiz", String(obj["result"] ?? "hata"));
    const mu = obj["modelUsage"];
    return {
      text: typeof obj["result"] === "string" ? (obj["result"] as string) : "",
      usage: (obj["usage"] as Record<string, unknown>) ?? {},
      cost: typeof obj["total_cost_usd"] === "number" ? (obj["total_cost_usd"] as number) : 0,
      model: mu && typeof mu === "object" ? (Object.keys(mu)[0] ?? model) : model,
    };
  },

  logUsage(kind: string, r: Yanit) {
    Depo.log({
      tur: kind,
      model: r.model,
      girdi: r.usage["input_tokens"] ?? 0,
      cache_yazma: r.usage["cache_creation_input_tokens"] ?? 0,
      cache_okuma: r.usage["cache_read_input_tokens"] ?? 0,
      cikti: r.usage["output_tokens"] ?? 0,
      usd_karsiligi: r.cost,
    });
  },
};
