import { withSupabase } from 'npm:@supabase/server@1'

function json(body: unknown, status = 200): Response {
  return Response.json(body, {
    status,
    headers: { 'Cache-Control': 'no-store' },
  })
}

function isUuid(value: unknown): value is string {
  return typeof value === 'string' &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value)
}

export default {
  fetch: withSupabase({ auth: 'user' }, async (request, context) => {
    if (request.method !== 'POST') return json({ error: 'Method not allowed.' }, 405)

    let body: { contract_id?: unknown }
    try {
      body = await request.json()
    } catch {
      return json({ error: 'Request body must be JSON.' }, 400)
    }
    if (!isUuid(body.contract_id)) return json({ error: 'A valid contract_id is required.' }, 400)

    const userId = context.userClaims?.id ?? context.jwtClaims?.sub
    if (!userId) return json({ error: 'Sign in before deleting a contract.' }, 401)

    const { data: contract, error: lookupError } = await context.supabase
      .from('contracts')
      .select('id, storage_path')
      .eq('id', body.contract_id)
      .maybeSingle()

    if (lookupError) {
      console.error('delete-contract: contract lookup failed', lookupError)
      return json({ error: 'Could not load this contract.' }, 500)
    }
    if (!contract) return json({ error: 'Contract not found.' }, 404)

    const { data: deleted, error: deleteError } = await context.supabaseAdmin
      .from('contracts')
      .delete()
      .eq('id', contract.id)
      .eq('user_id', userId)
      .select('id, storage_path')
      .maybeSingle()

    if (deleteError) {
      console.error('delete-contract: database removal failed', deleteError)
      return json({ error: 'Could not remove this contract record.' }, 500)
    }
    if (!deleted) return json({ error: 'Contract not found.' }, 404)

    const { error: storageError } = await context.supabaseAdmin.storage
      .from('contracts')
      .remove([deleted.storage_path])
    if (storageError) {
      console.error('delete-contract: storage removal failed after DB delete', storageError)
      return json({ deleted: true, storage_cleanup_pending: true })
    }

    return json({ deleted: true })
  }),
}
