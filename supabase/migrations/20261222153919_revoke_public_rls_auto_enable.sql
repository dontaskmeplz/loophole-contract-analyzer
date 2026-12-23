-- Keep the automatic RLS event trigger, but prevent API roles from invoking its function.
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
