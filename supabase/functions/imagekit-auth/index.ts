
import { withSupabase } from "npm:@supabase/server@1";

export default {
  fetch: withSupabase({ auth: "user" }, async (req, ctx) => {
    if (req.method !== "POST") {
      return Response.json(
        { error: "Método não permitido" },
        { status: 405 }
      );
    }

    let body;
    try {
      body = await req.json();
    } catch {
      return Response.json(
        { error: "JSON inválido" },
        { status: 400 }
      );
    }

    const estabelecimentoId = body?.estabelecimentoId;

    if (body?.tipo !== "avatar") {

    if (
      typeof estabelecimentoId !== "string" ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(estabelecimentoId)
    ) {
      return Response.json(
        { error: "Estabelecimento inválido" },
        { status: 400 }
      );
    }

    }

    const usuarioId = ctx.userClaims?.id;

    if (!usuarioId) {
      return Response.json(
        { error: "Usuário não autenticado" },
        { status: 401 }
      );
    }

    if (body?.tipo !== "avatar") {
    const { data, error } = await ctx.supabase
      .from("estabelecimentos")
      .select("id")
      .eq("id", estabelecimentoId)
      .eq("responsavel_id", usuarioId)
      .maybeSingle();

    if (error) {
      return Response.json(
        { error: "Erro ao verificar estabelecimento" },
        { status: 500 }
      );
    }

    if (!data) {
      return Response.json(
        { error: "Sem permissão para enviar imagens" },
        { status: 403 }
      );
    }

    }

    const privateKey = Deno.env.get("IMAGEKIT_PRIVATE_KEY");

    if (!privateKey) {
      return Response.json(
        { error: "ImageKit não configurado" },
        { status: 500 }
      );
    }

    const token = crypto.randomUUID();
    const expire = Math.floor(Date.now() / 1000) + 300;

    const key = await crypto.subtle.importKey(
      "raw",
      new TextEncoder().encode(privateKey),
      { name: "HMAC", hash: "SHA-1" },
      false,
      ["sign"]
    );

    const assinatura = await crypto.subtle.sign(
      "HMAC",
      key,
      new TextEncoder().encode(token + expire)
    );

    const signature = Array.from(
      new Uint8Array(assinatura)
    )
      .map((b) => b.toString(16).padStart(2, "0"))
      .join("");

    return Response.json({
      token,
      expire,
      signature,
    });
  }),
};
