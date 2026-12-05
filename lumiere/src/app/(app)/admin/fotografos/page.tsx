import { PhotographerManager } from "@/components/admin/PhotographerManager";
import { PagePlaceholder } from "@/components/layout/PagePlaceholder";
import { getCurrentUser } from "@/lib/auth";
import { getSupabaseEnv } from "@/lib/supabase/env";
import { createClient } from "@/lib/supabase/server";

export default async function AdminFotografosPage() {
  if (!getSupabaseEnv()) {
    return (
      <PagePlaceholder titulo="Fotógrafos" descricao="Gerencie os perfis e portfólios da equipe de fotografia.">
        <PhotographerManager
          photographers={[]}
          availableProfiles={[]}
          canManageDemo={false}
          canCreateDemo={false}
          loadError="Configure as variáveis do Supabase para carregar e gerenciar fotógrafos."
        />
      </PagePlaceholder>
    );
  }

  const [{ role }, supabase] = await Promise.all([getCurrentUser(), createClient()]);
  const [photographersResult, availableProfilesResult] = await Promise.all([
    supabase
      .from("photographer_management_directory")
      .select("*")
      .order("created_at", { ascending: false }),
    supabase
      .from("available_photographer_profiles")
      .select("*")
      .order("nome", { ascending: true }),
  ]);
  const loadError = photographersResult.error || availableProfilesResult.error
    ? "Não foi possível carregar os fotógrafos e perfis disponíveis. Tente novamente."
    : undefined;

  return (
    <PagePlaceholder titulo="Fotógrafos" descricao="Gerencie os perfis e portfólios da equipe de fotografia.">
      <PhotographerManager
        photographers={photographersResult.data ?? []}
        availableProfiles={availableProfilesResult.data ?? []}
        canManageDemo={role === "admin"}
        canCreateDemo={role === "admin" && Boolean(process.env.SUPABASE_SERVICE_ROLE_KEY)}
        loadError={loadError}
      />
    </PagePlaceholder>
  );
}
