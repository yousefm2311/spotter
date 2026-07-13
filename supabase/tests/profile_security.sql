begin;

select plan(12);

select has_function(
  'public',
  'register_current_device',
  array['text', 'text', 'text', 'text', 'text'],
  'register_current_device exists'
);

select function_privs_are(
  'public',
  'register_current_device',
  array['text', 'text', 'text', 'text', 'text'],
  'anon',
  array[]::text[],
  'anonymous cannot execute register_current_device'
);

select function_privs_are(
  'public',
  'register_current_device',
  array['text', 'text', 'text', 'text', 'text'],
  'authenticated',
  array['EXECUTE'],
  'authenticated can execute register_current_device'
);

select function_privs_are(
  'public',
  'rename_current_device',
  array['text', 'text'],
  'anon',
  array[]::text[],
  'anonymous cannot execute rename_current_device'
);

select table_privs_are(
  'public',
  'user_devices',
  'authenticated',
  array['SELECT'],
  'authenticated users cannot directly update user_devices'
);

select col_not_null('public', 'user_devices', 'installation_id_hash');

select is(
  position('revoked_at = null' in lower(pg_get_functiondef(
    'public.register_current_device(text,text,text,text,text)'::regprocedure
  ))),
  0,
  'normal device registration never clears revoked_at'
);

select like(
  pg_get_functiondef(
    'public.register_current_device(text,text,text,text,text)'::regprocedure
  ),
  '%public.user_devices.revoked_at is null%',
  'device registration only heartbeats active rows'
);

select has_function(
  'public',
  'create_saved_place',
  array['text', 'text', 'text', 'text', 'text', 'text', 'boolean'],
  'controlled saved place create RPC exists'
);

select function_privs_are(
  'public',
  'create_saved_place',
  array['text', 'text', 'text', 'text', 'text', 'text', 'boolean'],
  'anon',
  array[]::text[],
  'anonymous cannot execute create_saved_place'
);

select like(
  pg_get_functiondef(
    'public.create_saved_place(text,text,text,text,text,text,boolean)'::regprocedure
  ),
  '%pg_advisory_xact_lock%',
  'saved place create serializes per user for the 20-place limit'
);

select has_index(
  'public',
  'saved_places',
  'saved_places_one_default_per_user',
  'one default place per user is enforced'
);

select * from finish();

rollback;
